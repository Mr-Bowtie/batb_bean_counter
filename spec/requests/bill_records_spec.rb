require "rails_helper"

RSpec.describe "/bill_records", type: :request do
  let(:user) { User.create!(email: "tester@example.com", password: "password123") }
  let(:payment_source) { PaymentSource.create!(name: "Checking", payment_type: :checking_account) }
  let(:bill) do
    Bill.create!(name: "Rent", amount: 1_500_00, date_number: 5, payment_source:, show_each_paycheck: false)
  end
  let!(:bill_record) { BillRecord.create!(bill:, date: Date.new(2025, 1, 5), amount: bill.amount) }
  let!(:pay_period_breakdown) do
    PayPeriodBreakdown.create!(
      pay_date: Date.new(2025, 1, 1),
      pay_frequency: 14,
      paycheck_amount: 5_000_00
    ).tap do |breakdown|
      breakdown.bill_records << bill_record unless breakdown.bill_records.exists?(bill_record.id)
      breakdown.refresh_bill_total!
    end
  end

  before do
    sign_in user
  end

  describe "POST /create" do
    it "creates an ad hoc bill record on a pay period" do
      expect do
        post pay_period_breakdown_bill_records_path(pay_period_breakdown), params: {
          bill_record: {
            message: "Parking",
            date: "2025-01-06",
            amount: "25.00",
            paid: "0",
            return_to: pay_period_breakdown_path(pay_period_breakdown)
          }
        }
      end.to change(BillRecord, :count).by(1)

      new_record = BillRecord.last
      expect(response).to redirect_to(pay_period_breakdown_path(pay_period_breakdown))
      expect(new_record.bill).to be_nil
      expect(new_record.message).to eq("Parking")
      expect(new_record.amount).to eq(25_00)
      expect(pay_period_breakdown.reload.bill_total).to eq(1_525_00)
      expect(pay_period_breakdown.bill_records).to include(new_record)
    end
  end

  describe "quick status" do
    it "updates only the bill row and remaining due without navigating" do
      [["1", "Paid", "$0.00"], ["0", "Due", "$1500.00"]].each do |paid, label, remaining|
        patch paid_status_pay_period_breakdown_bill_record_path(pay_period_breakdown, bill_record),
              params: { bill_record: { paid: } }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

        expect(response).to have_http_status(:ok)
        expect(response.media_type).to eq("text/vnd.turbo-stream.html")
        streams = Nokogiri::HTML.fragment(response.body).css("turbo-stream")
        expect(streams.map { |stream| stream["target"] }).to contain_exactly("bill_record_#{bill_record.id}", "period-remaining-due")
        expect(streams.at_css(".status-toggle").text).to include(label)
        expect(streams.find { |stream| stream["target"] == "period-remaining-due" }.text).to include(remaining)
        expect(bill_record.reload.paid?).to eq(paid == "1")
      end
    end
  end

  describe "PATCH /update" do
    it "saves each quick status change without altering the bill amount" do
      period_path = pay_period_breakdown_path(pay_period_breakdown)

      [["1", 0], ["0", 1_500_00]].each do |paid, remaining|
        patch bill_record_path(bill_record), params: { bill_record: { paid:, return_to: period_path } }

        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(period_path)
        expect(bill_record.reload.paid?).to eq(paid == "1")
        expect(bill_record.amount).to eq(1_500_00)
        expect(pay_period_breakdown.reload.calculate[:bill_amount_remaining]).to eq(remaining)
      end
    end

    it "updates the bill record amount, redirects back to the pay period, and refreshes totals" do
      patch bill_record_path(bill_record), params: {
        bill_record: {
          amount: "200.00",
          paid: "0",
          return_to: pay_period_breakdown_path(pay_period_breakdown)
        }
      }

      expect(response).to redirect_to(pay_period_breakdown_path(pay_period_breakdown))
      expect(bill_record.reload.amount).to eq(200_00)
      expect(pay_period_breakdown.reload.bill_total).to eq(200_00)
      expect(pay_period_breakdown.calculate[:bill_amount_remaining]).to eq(200_00)
      expect(pay_period_breakdown.calculate[:leftover_funds]).to eq(4_800_00)
    end
  end
end
