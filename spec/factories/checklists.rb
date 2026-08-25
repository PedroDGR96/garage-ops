FactoryBot.define do
  factory :checklist do
    business
    association :order, factory: :order
    kind { "intake" }
    completed { false }
  end
end
