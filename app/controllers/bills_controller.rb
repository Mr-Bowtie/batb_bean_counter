class BillsController < ApplicationController
  before_action :set_bill, only: %i[ show edit update destroy ]

  # GET /bills or /bills.json
  def index
    @source_id = params.permit(:payment_source_id)[:payment_source_id].presence
    @bills = Bill.includes(:payment_source)
    @bills = @bills.where(payment_source_id: @source_id) if @source_id
  end

  # GET /bills/1 or /bills/1.json
  def show
  end

  # GET /bills/new
  def new
    @bill = Bill.new
  end

  # GET /bills/1/edit
  def edit
  end

  # GET /bills_in_period
  def show_bills_in_period
    filters = params.permit(:start_date, :end_date, :payment_source_id)
    @source_id = filters[:payment_source_id].presence
    @start_date, @end_date = filters.values_at(:start_date, :end_date)
    if @start_date.blank? && @end_date.blank?
      return redirect_to bills_path(payment_source_id: @source_id)
    end

    start_date = filter_date(@start_date)
    end_date = filter_date(@end_date)
    unless start_date && end_date && start_date <= end_date
      return redirect_to bills_path(payment_source_id: @source_id), alert: "Enter a start and end date in order."
    end

    @bill_records = BillUtils.gatherInPeriod(start_date, end_date, payment_source_id: @source_id)
    @period_balance = BillUtils.sum_paid_records(@bill_records)
  end

  # POST /bills or /bills.json
  def create
    @bill = Bill.new(bill_params)
    @bill.amount = CurrencyUtils.convert_currency_for_submit(bill_params[:amount])

    respond_to do |format|
      if @bill.save
        format.html { redirect_to bills_path, notice: "Bill was successfully created." }
        format.json { render :show, status: :created, location: @bill }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @bill.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /bills/1 or /bills/1.json
  def update
    trans_params = bill_params
    trans_params[:amount] = CurrencyUtils.convert_currency_for_submit(bill_params[:amount])

    respond_to do |format|
      if @bill.update(trans_params)
        format.html { redirect_to bills_path, notice: "Bill was successfully updated." }
        format.json { render :show, status: :ok, location: @bill }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @bill.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /bills/1 or /bills/1.json
  def destroy
    @bill.destroy!

    respond_to do |format|
      format.html { redirect_to bills_path, status: :see_other, notice: "Bill was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private
    def filter_date(value)
      Date.iso8601(value) if value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/)
    rescue Date::Error
      nil
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_bill
      @bill = Bill.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def bill_params
      params.require(:bill).permit(:name, :date_number, :due_month, :amount, :payment_source_id, :show_each_paycheck)
    end
end
