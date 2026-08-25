FactoryBot.define do
  factory :checklist_item do
    business
    association :checklist, factory: :checklist
    category { "Test Category" }
    name { "Test Item" }
    checked { false }
    notes { nil }
    position { 0 }
  end
end
