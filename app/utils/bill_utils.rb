class BillUtils
  # @param start_date [Date]
  # @param end_date [Date]
  # @return Array<BillRecord>
  def self.gatherInPeriod(start_date, end_date, payment_source_id: nil)
    return [] if start_date.blank? || end_date.blank? || end_date < start_date

    # create an in memory hash to quickly reference the correct, in context date, given the date number from the bill.
    date_correlations = {}
    start_date.upto(end_date) { |date| date_correlations[date.day] = date }

    # gather all bills relevant to the given period
    bills = Bill.where(date_number: date_correlations.keys)
    bills = bills.where(payment_source_id:) if payment_source_id
    bill_ids = bills.ids
    # Find any records for those bills in the given period
    found_records = BillRecord.where(date: start_date..end_date, bill_id: bill_ids)

    # find any bills that are missing records for the current date range
    missing_bill_ids = bill_ids - found_records.pluck(:bill_id)

    # if missing_bill_ids has any ids, create a new record for that bill id
    # use bill date_number and the date_correlations to set the correct date
    unless missing_bill_ids.empty?
      missing_bill_ids.each do  |id|
        bill = Bill.find(id)
        new_record = BillRecord.create(bill_id: id, date: date_correlations[bill.date_number], amount: bill.amount)
      end
      found_records = BillRecord.where(date: start_date..end_date, bill_id: bill_ids)
    end

    found_records.joins(:bill).includes(bill: :payment_source).order("bills.date_number").to_a
  end

  def self.createInPeriod(start_date, end_date)
    return [] if start_date.blank? || end_date.blank? || end_date < start_date

    # create an in memory hash to quickly reference the correct, in context date, given the date number from the bill.
    date_correlations = {}
    start_date.upto(end_date) { |date| date_correlations[date.day] = date }

    new_records = []
    # gather all bills relevant to the given period
    Bill.where(date_number: date_correlations.keys).each do |bill|
      new_record = BillRecord.create(bill_id: bill.id, date: date_correlations[bill.date_number], amount: bill.amount)
      new_records << new_record
    end

    new_records
  end

  # @param records Array<BillRecord>
  # @return Integer sum of bill amounts in cents
  def self.sum_paid_records(records)
    records = Array(records)
    return 0 if records.empty?

    records.reject(&:paid).sum { |record| record.amount.to_i }
  end

  def self.sum_records_total(records)
    records = Array(records)
    return 0 if records.empty?

    records.sum { |record| record.amount.to_i }
  end
end
