FactoryBot.define do
  factory :checklist_item do
    business
    association :checklist, factory: :checklist
    category { "Test Category" }
    sequence(:name) { |n| "Test Item #{n}" }
    checked { false }
    notes { nil }
    position { 0 }
  end
end
