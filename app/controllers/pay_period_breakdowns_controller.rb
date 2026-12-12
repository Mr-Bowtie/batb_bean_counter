class PayPeriodBreakdownsController < ApplicationController
  before_action :set_pay_period_breakdown, only: %i[ show edit update destroy ]

  # GET /pay_period_breakdowns or /pay_period_breakdowns.json
  def index
    @pay_period_breakdowns = PayPeriodBreakdown.all
  end

  # GET /pay_period_breakdowns/1 or /pay_period_breakdowns/1.json
  def show
    @bill_records = @pay_period_breakdown.bill_records
                                      .includes(bill: :payment_source)
                                      .left_outer_joins(:bill)
                                      .order(Arel.sql("bill_records.date ASC, bills.date_number ASC NULLS LAST, bill_records.id ASC"))
    @new_bill_record = BillRecord.new(date: @pay_period_breakdown.pay_date)
    @calculation = @pay_period_breakdown.calculate
    @remaining_bill_total_cents = @calculation[:bill_amount_remaining]
  end

  # GET /pay_period_breakdowns/new
  def new
    @pay_period_breakdown = PayPeriodBreakdown.new
    @pay_period_breakdown.build_default_allocations
  end

  # GET /pay_period_breakdowns/1/edit
  def edit
    @pay_period_breakdown.build_default_allocations
  end

  # POST /pay_period_breakdowns or /pay_period_breakdowns.json
  def create
    @pay_period_breakdown = PayPeriodBreakdown.new(processed_pay_period_breakdown_params)

    respond_to do |format|
      if @pay_period_breakdown.save
        format.html { redirect_to @pay_period_breakdown, notice: "Pay period breakdown was successfully created." }
        format.json { render :show, status: :created, location: @pay_period_breakdown }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @pay_period_breakdown.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /pay_period_breakdowns/1 or /pay_period_breakdowns/1.json
  def update
    respond_to do |format|
      if @pay_period_breakdown.update(processed_pay_period_breakdown_params)
        format.html { redirect_to @pay_period_breakdown, notice: "Pay period breakdown was successfully updated." }
        format.json { render :show, status: :ok, location: @pay_period_breakdown }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @pay_period_breakdown.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /pay_period_breakdowns/1 or /pay_period_breakdowns/1.json
  def destroy
    @pay_period_breakdown.destroy!

    respond_to do |format|
      format.html { redirect_to pay_period_breakdowns_path, status: :see_other, notice: "Pay period breakdown was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_pay_period_breakdown
      @pay_period_breakdown = PayPeriodBreakdown.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def pay_period_breakdown_params
      params.require(:pay_period_breakdown).permit(
        :paycheck_amount,
        :pay_date,
        :pay_frequency,
        pay_period_allocations_attributes: [
          :id,
          :label,
          :percentage,
          :_destroy
        ]
      )
    end

    def processed_pay_period_breakdown_params
      permitted_params = pay_period_breakdown_params.to_h

      if permitted_params["paycheck_amount"].present?
        permitted_params["paycheck_amount"] = CurrencyUtils.convert_currency_for_submit(permitted_params["paycheck_amount"])
      end

      permitted_params
    end
end
