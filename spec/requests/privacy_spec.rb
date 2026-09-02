# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Privacy policy", type: :request do
  it "shows the privacy policy with a fallback business name for guests" do
    get privacy_policy_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(I18n.t("privacy.title"))
    expect(response.body).to include("FoodTruckOps")
  end

  it "uses the current business name when a user is signed in" do
    business = create(:business, name: "Oficina Teste")
    owner = Tenancy.with_business(business) { create(:user, :owner, business: business) }

    login_as owner, scope: :user
    get privacy_policy_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Oficina Teste")
  end
end
