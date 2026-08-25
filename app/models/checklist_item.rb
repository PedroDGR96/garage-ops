class ChecklistItem < ApplicationRecord
  include BusinessScoped
  include TenantChild

  belongs_to :checklist

  validates :name, presence: true
  validates :category, presence: true

  scope :by_category, ->(category) { where(category: category).order(:position) }
  scope :unchecked, -> { where(checked: false) }
  scope :checked, -> { where(checked: true) }
  validates :name, uniqueness: { scope: :checklist_id }
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :ordered, -> { order(:position) }
  scope :pending, -> { where(checked: false) }
  scope :done, -> { where(checked: true) }
end
