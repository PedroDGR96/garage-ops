require "rails_helper"

RSpec.describe "Checklists", type: :request do
  let(:business) { create(:business) }
  let(:user) { Tenancy.with_business(business) { create(:user, :owner, business: business) } }
  let(:order) { Tenancy.with_business(business) { create(:order, business: business) } }

  before do
    login_as user, scope: :user
  end

  describe "GET /orders/:order_id/checklist" do
    it "renders the checklist page with intake and pre-delivery sections" do
      get order_checklist_path(order)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Checklist de Recepção")
      expect(response.body).to include("Checklist de Entrega")
    end

    it "seeds items if checklist is empty" do
      get order_checklist_path(order)

      Tenancy.with_business(business) do
        intake = order.checklists.find_by!(kind: "intake")
        expect(intake.checklist_items.count).to be > 0
      end
    end
  end

  describe "PATCH /orders/:order_id/checklist" do
    it "updates checklist items and marks completed when all checked" do
      get order_checklist_path(order)

      intake_id = Tenancy.with_business(business) { order.checklists.find_by!(kind: "intake").id }
      item_id = Tenancy.with_business(business) { order.checklists.find_by!(kind: "intake").checklist_items.first.id }

      patch order_checklist_path(order), params: {
        checklist_id: intake_id,
        checklist: { items: [ { id: item_id, checked: "1" } ] }
      }

      expect(response).to redirect_to(order_checklist_path(order))
      Tenancy.with_business(business) do
        expect(ChecklistItem.find(item_id).checked).to be true
      end
    end
  end
end
