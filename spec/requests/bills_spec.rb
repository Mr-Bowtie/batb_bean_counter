require "rails_helper"

RSpec.describe "/bills", type: :request do
  let(:checking) { PaymentSource.create!(name: "Checking", payment_type: :checking_account) }
  let(:card) { PaymentSource.create!(name: "Card", payment_type: :credit_card) }

  before do
    sign_in User.create!(email: "bills@example.com", password: "password123")
    Bill.create!(name: "Home Internet", amount: 6500, date_number: 8, payment_source: card)
    Bill.create!(name: "Mobile Plan", amount: 5600, date_number: 16, payment_source: card)
    Bill.create!(name: "Electric", amount: 8250, date_number: 11, payment_source: checking)
  end

  it "filters recurring bills by source without dates" do
    get show_bills_in_period_path, params: { payment_source_id: card.id }
    follow_redirect!

    expect(response.body).to include("Home Internet", "Mobile Plan")
    expect(response.body).not_to include("Electric")
  end

  it "applies source and date together to the cards and remaining total" do
    get show_bills_in_period_path, params: { payment_source_id: card.id, start_date: "2026-11-09", end_date: "2026-11-16" }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Mobile Plan", "$56.00")
    expect(response.body).not_to include("Home Internet", "Electric", "$82.50")
  end

  it "shows a yearly bill once per due year, including across a multi-year filter" do
    post bills_path(format: :json), params: {
      bill: { name: "Annual Permit", amount: "120.00", date_number: 15, due_month: 10, payment_source_id: card.id }
    }
    expect(response).to have_http_status(:created)
    expect(response.parsed_body.fetch("due_month")).to eq(10)

    bill_id = response.parsed_body.fetch("id")
    get edit_bill_path(bill_id)
    expect(response).to have_http_status(:ok)
    expect(Nokogiri::HTML(response.body).at_css("#bill_due_month option[selected]").text).to eq("October")

    get show_bills_in_period_path, params: { start_date: "2026-11-15", end_date: "2026-11-15" }
    expect(response.body).not_to include("Annual Permit")

    2.times do
      get show_bills_in_period_path, params: { start_date: "2026-10-15", end_date: "2027-10-15" }
      expect(response).to have_http_status(:ok)
      expect(response.body.scan("Annual Permit").size).to eq(2)
    end

    patch bill_path(bill_id, format: :json), params: { bill: { amount: "150.00", due_month: 11 } }
    expect(response.parsed_body.fetch("due_month")).to eq(11)

    get show_bills_in_period_path, params: { start_date: "2026-10-15", end_date: "2026-10-15" }
    expect(response.body).not_to include("Annual Permit")

    get show_bills_in_period_path, params: { start_date: "2026-11-15", end_date: "2026-11-15" }
    expect(response.body).to include("Annual Permit", "$150.00")

    occurrence = BillRecord.find_by!(bill_id:, date: "2026-11-15")
    patch bill_record_path(occurrence, format: :json), params: { bill_record: { date: "2027-11-15" } }
    expect(response).to have_http_status(422)
    expect(response.parsed_body.fetch("date")).to include("must stay in the yearly bill's occurrence year")
  end

  it "preserves monthly history when a bill becomes yearly" do
    bill = Bill.find_by!(name: "Home Internet")
    bill.bill_records.create!(date: Date.new(2026, 1, 8), amount: 6500, paid: true)

    patch bill_path(bill, format: :json), params: { bill: { amount: "120.00", due_month: 10 } }
    expect(response).to have_http_status(:ok)

    get show_bills_in_period_path, params: { start_date: "2026-01-08", end_date: "2026-01-08" }
    expect(response.body).to include("Home Internet", "$65.00")

    get show_bills_in_period_path, params: { start_date: "2026-10-08", end_date: "2026-10-08" }
    expect(response.body).to include("Home Internet", "$120.00")
  end

  it "rejects invalid yearly dates and yearly bills also set to every paycheck" do
    post bills_path(format: :json), params: {
      bill: { name: "Annual Permit", amount: "120.00", date_number: 30, due_month: 2,
              payment_source_id: card.id, show_each_paycheck: true }
    }

    expect(response).to have_http_status(422)
    expect(response.parsed_body.keys).to contain_exactly("date_number", "show_each_paycheck")
  end
end
