class Checklist < ApplicationRecord
  include BusinessScoped
  include TenantChild

  belongs_to :order
  has_many :checklist_items, dependent: :destroy

  validates :kind, presence: true, inclusion: { in: %w[intake pre_delivery kitchen] }
  validates :kind, uniqueness: { scope: :order_id }

  scope :intake, -> { where(kind: "intake") }
  scope :pre_delivery, -> { where(kind: "pre_delivery") }
  scope :kitchen, -> { where(kind: "kitchen") }

  def all_items_checked?
    checklist_items.where(checked: false).none?
  end

  def ensure_items!
    return if checklist_items.any?

    order = Order.find(order_id)
    category_groups = case kind
    when "intake" then order.send(:intake_checklist_items)
    when "pre_delivery" then order.send(:pre_delivery_checklist_items)
    else return
    end

    position = 1
    category_groups.each do |category, items|
      items.each do |name|
        checklist_items.create!(
          category: category,
          name: name,
          position: position,
          business: business
        )
        position += 1
      end
    end
  end

  def items_by_category
    checklist_items.order(:position).group_by(&:category)
  end

  def completion_percentage
    total = checklist_items.count
    return 0 if total.zero?

    (checklist_items.where(checked: true).count.to_f / total * 100).round(1)
  end
end
