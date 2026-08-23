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
    @workshop_queue_count = Order.workshop_queue.count

    last_week = 7.days.ago.beginning_of_day..Date.current.end_of_day
    @weekly_revenue = Payment.where(status: :succeeded, created_at: last_week).sum(:amount)
    @weekly_orders = Order.purchases.where(created_at: last_week).count

    if current_user.cashier?
      @open_shift = CashRegister.open.find_by(user: current_user)
    end
  end
end
