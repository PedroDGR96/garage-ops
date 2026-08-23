FactoryBot.define do
  factory :user do
    association :business
    sequence(:name) { |n| "User #{n}" }
    email { "user#{SecureRandom.hex(4)}@example.test" }
    role { "owner" }
    password { "password123" }
    password_confirmation { "password123" }

    to_create do |user|
      Tenancy.with_business(user.business) { user.save! }
    end

    trait :owner do
      role { "owner" }
    end

    trait :admin do
      role { "admin" }
    end

    trait :cashier do
      role { "cashier" }
    end

    trait :workshop do
      role { "workshop" }
    end
  end
end
