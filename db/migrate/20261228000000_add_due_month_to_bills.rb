class AddDueMonthToBills < ActiveRecord::Migration[7.2]
  def change
    add_column :bills, :due_month, :integer
    add_column :bill_records, :recurrence_year, :integer
    add_index :bill_records, [ :bill_id, :recurrence_year ], unique: true, where: "recurrence_year IS NOT NULL"
  end
end
