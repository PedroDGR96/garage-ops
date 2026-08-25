class Checklist < ApplicationRecord
  include BusinessScoped
  include TenantChild

  belongs_to :order
  has_many :checklist_items, dependent: :destroy

  validates :kind, presence: true, inclusion: { in: %w[intake pre_delivery] }
  validates :kind, uniqueness: { scope: :order_id }

  scope :intake, -> { where(kind: "intake") }
  scope :pre_delivery, -> { where(kind: "pre_delivery") }

  def all_items_checked?
    checklist_items.where(checked: false).none?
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
