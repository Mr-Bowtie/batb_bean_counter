# == Schema Information
#
# Table name: bills
#
#  id                 :bigint           not null, primary key
#  amount             :integer
#  date_number        :integer
#  due_month          :integer
#  name               :string
#  show_each_paycheck :boolean          default(FALSE)
#  tags               :text             default([]), is an Array
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  payment_source_id  :integer
#
class Bill < ApplicationRecord
  belongs_to :payment_source
  has_many :bill_records
  validates :name, :amount, :date_number, :payment_source_id, presence: true
  validates :due_month, numericality: { only_integer: true, in: 1..12 }, allow_nil: true
  validates :date_number, numericality: { only_integer: true, in: 1..31 }, if: :yearly?
  validates :amount, numericality: { greater_than_or_equal_to: 0 }, if: :yearly?
  validate :validate_yearly_schedule, if: :yearly?
  after_update :discard_yearly_previews, if: :yearly_schedule_changed?

  def yearly?
    !due_month.nil?
  end

  def yearly_due_date(year)
    last_day = Date.new(year, due_month, -1).day
    Date.new(year, due_month, [ date_number, last_day ].min)
  end

  private

  def yearly_schedule_changed?
    (yearly? || saved_change_to_due_month?) &&
      (saved_change_to_due_month? || saved_change_to_date_number? || saved_change_to_amount?)
  end

  def discard_yearly_previews
    bill_records.where.not(recurrence_year: nil).where(paid: [ false, nil ])
      .where("bill_records.updated_at = bill_records.created_at").where.missing(:pay_period_breakdowns).delete_all
  end

  def validate_yearly_schedule
    errors.add(:show_each_paycheck, "must be off for yearly bills") if show_each_paycheck?
    return if errors[:due_month].any? || errors[:date_number].any?

    # February 29 falls on February 28 in non-leap years.
    errors.add(:date_number, "is not valid for the selected month") unless Date.valid_date?(2000, due_month, date_number)
  end
end
