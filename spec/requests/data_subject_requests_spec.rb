# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Data Subject Requests", type: :request do
  let(:business) { create(:business) }
  let(:owner) { Tenancy.with_business(business) { create(:user, :owner, business: business) } }
  let(:cashier) { Tenancy.with_business(business) { create(:user, :cashier, business: business) } }

  def create_dsar(attrs = {})
    Tenancy.with_business(business) { create(:data_subject_request, business: business, **attrs) }
  end

  describe "GET /data_subject_requests" do
    it "lists the business DSARs for an owner" do
      dsar = create_dsar(request_type: "deletion")

      login_as owner, scope: :user
      get data_subject_requests_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(dsar.data_subject_email)
      expect(response.body).to include(I18n.t("compliance.dsar.title"))
    end

    it "forbids a cashier" do
      login_as cashier, scope: :user
      get data_subject_requests_path

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "GET /data_subject_requests/new" do
    it "allows an owner to build a new DSAR" do
      login_as owner, scope: :user
      get new_data_subject_request_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("compliance.dsar.new"))
    end
  end

  describe "GET /data_subject_requests/:id" do
    it "shows a DSAR belonging to the current business" do
      dsar = create_dsar

      login_as owner, scope: :user
      get data_subject_request_path(dsar)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(dsar.data_subject_email)
    end

    it "does not expose a DSAR from another business" do
      other = create(:business)
      dsar = Tenancy.with_business(other) { create(:data_subject_request, business: other) }

      login_as owner, scope: :user
      get data_subject_request_path(dsar)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /data_subject_requests" do
    let(:valid_params) do
      {
        data_subject_request: {
          data_subject_email: "titular@example.com",
          request_type: "access",
          description: "Quero acessar meus dados.",
          status: "pending"
        }
      }
    end

    it "creates a DSAR scoped to the current business" do
      login_as owner, scope: :user

      expect { post data_subject_requests_path, params: valid_params }
        .to change { Tenancy.with_business(business) { DataSubjectRequest.count } }.by(1)

      expect(response).to redirect_to(data_subject_requests_path)
      dsar = Tenancy.with_business(business) { DataSubjectRequest.last }
      expect(dsar.business_id).to eq(business.id)
      expect(dsar.ip_address).to be_present
    end

    it "re-renders the form when params are invalid" do
      login_as owner, scope: :user
      post data_subject_requests_path,
           params: { data_subject_request: { data_subject_email: "", request_type: nil } }

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "PATCH /data_subject_requests/:id" do
    it "lets an owner complete a pending DSAR and stamps completed_at" do
      dsar = create_dsar

      login_as owner, scope: :user
      patch data_subject_request_path(dsar),
            params: { data_subject_request: { status: "completed", response_notes: "Enviado." } }

      expect(response).to redirect_to(data_subject_request_path(dsar))
      expect(Tenancy.with_business(business) { dsar.reload.status }).to eq("completed")
      expect(Tenancy.with_business(business) { dsar.reload.completed_at }).to be_present
    end

    it "forbids a cashier from updating a DSAR" do
      dsar = create_dsar

      login_as cashier, scope: :user
      patch data_subject_request_path(dsar),
            params: { data_subject_request: { status: "completed" } }

      expect(response).to have_http_status(:forbidden)
    end
  end
end
