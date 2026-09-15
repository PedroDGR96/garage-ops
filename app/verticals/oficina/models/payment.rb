class Payment < ApplicationRecord
  include BusinessScoped
  include TenantChild

  enum :method, { cash: "cash", pix: "pix", card: "card" }
  enum :status, { succeeded: "succeeded", refunded: "refunded", pending: "pending", failed: "failed" }, default: :succeeded

  belongs_to :order
  belongs_to :cash_register, optional: true

  validates :amount, numericality: { greater_than: 0 }
  validates_parent_business_for :order, :cash_register
  validate :cannot_exceed_order_balance

  scope :successful, -> { where(status: :succeeded) }

  private

  def cannot_exceed_order_balance
    return if order.nil? || order.total.nil? || order.total.zero?

    paid_so_far = order.paid_amount.to_i + amount.to_i
    if (paid_so_far) > order.total
      errors.add(:amount, :exceeds_order_total)
    end
  end
end
