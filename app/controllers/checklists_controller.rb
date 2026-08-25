class ChecklistsController < AuthenticatedController
  before_action :set_order

  def show
    authorize Checklist
    @intake = @order.checklists.find_or_create_by!(kind: "intake", business: @order.business)
    @pre_delivery = @order.checklists.find_or_create_by!(kind: "pre_delivery", business: @order.business)

    @intake.ensure_items! if @intake.checklist_items.empty?
    @pre_delivery.ensure_items! if @pre_delivery.checklist_items.empty?
  end

  def update
    checklist = @order.checklists.find(params[:checklist_id])
    authorize checklist
    items_params = params.require(:checklist).permit(items: %i[id checked notes])

    ActiveRecord::Base.transaction do
      (items_params[:items] || []).each do |item_data|
        item = checklist.checklist_items.find(item_data[:id])
        item.update!(
          checked: item_data[:checked] == "1" || item_data[:checked] == true,
          notes: item_data[:notes]
        )
      end

      checklist.update!(completed: checklist.checklist_items.any? && checklist.all_items_checked?)
    end

    redirect_to order_checklist_path(@order), notice: t("checklists.updated")
  end

  private

  def set_order
    @order = Order.find(params[:order_id])
  end
end
