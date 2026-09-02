require "rails_helper"

RSpec.describe "Password changes", type: :request do
  let(:business) { create(:business) }
  let(:user) do
    Tenancy.with_business(business) do
      create(:user, :owner, business: business,
                            password: "CurrentPass1!", password_confirmation: "CurrentPass1!",
                            force_password_change: true)
    end
  end

  before { login_as user, scope: :user }

  describe "GET /password_change/edit" do
    it "renders the change form" do
      get edit_password_change_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe "PATCH /password_change" do
    context "with a valid password" do
      it "updates the password, clears the force flag and audits" do
        patch password_change_path, params: { user: { password: "NewSecret1!", password_confirmation: "NewSecret1!" } }

        expect(response).to redirect_to(root_path)
        expect(user.reload.valid_password?("NewSecret1!")).to be(true)
        expect(user.force_password_change).to be(false)
        expect(Tenancy.with_business(business) { AuditLog.where(action: "password_changed", resource_id: user.id).exists? }).to be(true)
      end
    end

    context "with a mismatched confirmation" do
      it "re-renders the form unprocessable and changes nothing" do
        patch password_change_path, params: { user: { password: "NewSecret1!", password_confirmation: "Different1!" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(user.reload.valid_password?("CurrentPass1!")).to be(true)
        expect(user.force_password_change).to be(true)
      end
    end

    context "when not signed in" do
      it "redirects to the sign in page" do
        logout(:user)

        patch password_change_path, params: { user: { password: "NewSecret1!", password_confirmation: "NewSecret1!" } }

        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
