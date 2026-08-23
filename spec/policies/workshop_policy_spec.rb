require "rails_helper"

RSpec.describe WorkshopPolicy do
  let(:business) { create(:business) }

  def staff(role)
    Tenancy.with_business(business) { create(:user, role, business: business) }
  end

  describe "#show?" do
    it "lets every staff role open the workshop display" do
      %i[owner cashier workshop].each do |role|
        expect(described_class.new(staff(role), :workshop).show?).to be(true)
      end
    end
  end
end
