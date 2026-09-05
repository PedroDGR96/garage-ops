class ServiceVisit < ApplicationRecord
  include BusinessScoped
  include TenantChild

  # Table kept as `deliveries` per the oficina pass scope; only the domain
  # vocabulary moved.
  self.table_name = "deliveries"

  enum :status, { pending: "pending", in_service: "in_service", done: "done" }, default: :pending

  belongs_to :order

  validates_parent_business_for :order

  attribute :started_at, :datetime
  attribute :done_at, :datetime
end
