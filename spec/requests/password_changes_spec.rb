require "rails_helper"

RSpec.describe PasswordChangesController, type: :request do
  let(:business) { create(:business) }

  def staff(role)
    Tenancy.with_business(business) { create(:user, role, business: business) }
  end

  let(:owner) { staff(:owner) }
  let(:admin) { staff(:admin) }
  let(:cashier) { staff(:cashier) }

  describe "GET /password_change/edit" do
    it "renders the form for a user who must change their password" do
      login_as owner, scope: :user
      Tenancy.with_business(business) { owner.update_column(:force_password_change, true) }

      get "/password_change/edit"
      expect(response).to have_http_status(:ok)
    end

    it "allows access even if the user does not need a password change" do
      login_as owner, scope: :user

      get "/password_change/edit"
      expect(response).to have_http_status(:ok)
    end
  end

  describe "PATCH /password_change" do
    it "updates the password and clears force_password_change" do
      login_as owner, scope: :user
      Tenancy.with_business(business) { owner.update_column(:force_password_change, true) }

      patch "/password_change", params: {
        user: { password: "newsecurepass", password_confirmation: "newsecurepass" }
      }

      expect(response).to redirect_to("/")
      user = Tenancy.with_business(business) { owner.reload }
      expect(user.force_password_change).to be false
    end

    it "re-renders the form on validation failure" do
      login_as owner, scope: :user
      Tenancy.with_business(business) { owner.update_column(:force_password_change, true) }

      patch "/password_change", params: {
        user: { password: "short", password_confirmation: "different" }
      }

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end
end
