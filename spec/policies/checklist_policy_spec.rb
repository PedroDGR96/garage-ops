require "rails_helper"

RSpec.describe ChecklistPolicy do
  let(:business) { create(:business) }

  def staff(role)
    Tenancy.with_business(business) { create(:user, role, business: business) }
  end

  def checklist
    order = Tenancy.with_business(business) { create(:order, business: business) }
    Tenancy.with_business(business) { create(:checklist, order: order, business: business) }
  end

  describe "#show?" do
    it "allows owner" do
      expect(described_class.new(staff(:owner), checklist).show?).to be true
    end

    it "allows cashier" do
      expect(described_class.new(staff(:cashier), checklist).show?).to be true
    end

    it "allows workshop" do
      expect(described_class.new(staff(:workshop), checklist).show?).to be true
    end
  end

  describe "#update?" do
    it "allows owner" do
      expect(described_class.new(staff(:owner), checklist).update?).to be true
    end

    it "allows cashier" do
      expect(described_class.new(staff(:cashier), checklist).update?).to be true
    end

    it "allows workshop" do
      expect(described_class.new(staff(:workshop), checklist).update?).to be true
    end
  end
end
