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
end
