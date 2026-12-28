module BillsHelper
  def bill_due_label(bill)
    return "Day #{bill.date_number}" unless bill.yearly?

    "#{Date::MONTHNAMES[bill.due_month]} #{bill.date_number} (yearly)"
  end
end
