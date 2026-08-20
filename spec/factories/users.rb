FactoryBot.define do
  factory :user do
    association :business
    sequence(:name) { |n| "User #{n}" }
    email { "user#{SecureRandom.hex(4)}@example.test" }
    role { "owner" }
    password { "password123" }
    password_confirmation { "password123" }

    trait :owner do
      role { "owner" }
    end

    trait :cashier do
      role { "cashier" }
    end

    trait :kitchen do
      role { "kitchen" }
    end
  end
end
