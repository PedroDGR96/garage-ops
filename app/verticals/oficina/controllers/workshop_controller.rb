class WorkshopController < AuthenticatedController
  before_action :set_order, only: %i[start done]

  def show
    authorize :workshop, :show?
    @orders = Current.business.orders.workshop_queue
    @completed = Current.business.orders.workshop_completed
  end

  def start
    authorize @order, :start_cooking?
    OrderLifecycle.new(@order, current_user).start_cooking!
    redirect_back fallback_location: workshop_path, notice: t("workshop.started")
  rescue OrderLifecycle::IllegalTransition
    redirect_back fallback_location: workshop_path, alert: t("workshop.cannot_start")
  end

  def done
    authorize @order, :mark_ready?
    OrderLifecycle.new(@order, current_user).mark_ready!
    redirect_back fallback_location: workshop_path, notice: t("workshop.ready")
  rescue OrderLifecycle::IllegalTransition
    redirect_back fallback_location: workshop_path, alert: t("workshop.cannot_ready")
  end

  private

  def set_order
    @order = Current.business.orders.find(params[:id])
  end
end
