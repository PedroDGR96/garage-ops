class HomeController < AuthenticatedController
  def index
    authorize :home, :index?

    today = Date.current.beginning_of_day..Date.current.end_of_day

    @today_orders = Order.where(created_at: today)
    @today_revenue = @today_orders.purchases.joins(:payments)
                                .where(payments: { status: :succeeded })
                                .sum(:amount)
    @active_count = @today_orders.active.count
    @total_today = @today_orders.where.not(status: :draft).count
    @kitchen_queue_count = Order.kitchen_queue.count

    if current_user.cashier?
      @open_shift = CashRegister.open.find_by(user: current_user)
    end
  end
end
