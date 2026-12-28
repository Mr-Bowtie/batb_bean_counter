# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 2026_12_28_000000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "bill_records", force: :cascade do |t|
    t.integer "bill_id"
    t.boolean "paid", default: false
    t.date "date"
    t.text "message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "amount", null: false
    t.integer "recurrence_year"
    t.index ["bill_id", "recurrence_year"], name: "index_bill_records_on_bill_id_and_recurrence_year", unique: true, where: "(recurrence_year IS NOT NULL)"
  end

  create_table "bill_records_pay_period_breakdowns", id: false, force: :cascade do |t|
    t.bigint "bill_record_id"
    t.bigint "pay_period_breakdown_id"
    t.index ["bill_record_id"], name: "index_bill_records_pay_period_breakdowns_on_bill_record_id"
    t.index ["pay_period_breakdown_id"], name: "idx_on_pay_period_breakdown_id_c7a1b0aab0"
  end

  create_table "bills", force: :cascade do |t|
    t.string "name"
    t.integer "date_number"
    t.integer "amount"
    t.integer "payment_source_id"
    t.text "tags", default: [], array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "show_each_paycheck", default: false
    t.integer "due_month"
  end

  create_table "pay_period_allocations", force: :cascade do |t|
    t.bigint "pay_period_breakdown_id", null: false
    t.string "label", null: false
    t.integer "percentage", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pay_period_breakdown_id"], name: "index_pay_period_allocations_on_pay_period_breakdown_id"
  end

  create_table "pay_period_breakdowns", force: :cascade do |t|
    t.integer "paycheck_amount"
    t.date "pay_date"
    t.date "next_pay_date"
    t.integer "pay_frequency"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "bill_total"
  end

  create_table "payment_sources", force: :cascade do |t|
    t.string "name"
    t.integer "payment_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "pay_period_allocations", "pay_period_breakdowns"
end
