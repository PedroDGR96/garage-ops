require "rails_helper"

RSpec.describe Checklist do
  let(:business) { create(:business) }

  around do |example|
    Tenancy.with_business(business) { example.run }
  end

  def within_tenant(&block)
    Tenancy.with_business(business, &block)
  end

  describe "validations" do
    it "validates kind inclusion" do
      checklist = within_tenant do
        order = create(:order, business: business)
        build(:checklist, order: order, business: business, kind: "invalid")
      end

      expect(checklist).not_to be_valid
      expect(checklist.errors[:kind]).to be_present
    end

    it "validates kind uniqueness per order" do
      within_tenant do
        order = create(:order, business: business)
        create(:checklist, order: order, business: business, kind: "intake")
        duplicate = build(:checklist, order: order, business: business, kind: "intake")

        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:kind]).to be_present
      end
    end
  end

  describe "items_by_category" do
    it "groups items by category in order" do
      checklist = within_tenant do
        order = create(:order, business: business)
        cl = create(:checklist, order: order, business: business, kind: "intake")
        create(:checklist_item, checklist: cl, business: business, category: "A", name: "Item 1", position: 2)
        create(:checklist_item, checklist: cl, business: business, category: "A", name: "Item 2", position: 1)
        create(:checklist_item, checklist: cl, business: business, category: "B", name: "Item 3", position: 3)
        cl
      end

      grouped = checklist.items_by_category
      expect(grouped.keys).to eq([ "A", "B" ])
      expect(grouped["A"].map(&:name)).to eq([ "Item 2", "Item 1" ])
      expect(grouped["B"].map(&:name)).to eq([ "Item 3" ])
    end
  end

  describe "completion_percentage" do
    it "calculates percentage of checked items" do
      checklist = within_tenant do
        order = create(:order, business: business)
        cl = create(:checklist, order: order, business: business, kind: "intake")
        create(:checklist_item, checklist: cl, business: business, checked: true)
        create(:checklist_item, checklist: cl, business: business, checked: true)
        create(:checklist_item, checklist: cl, business: business, checked: false)
        cl
      end

      expect(checklist.completion_percentage).to eq(66.7)
    end

    it "returns 0 for empty checklist" do
      checklist = within_tenant do
        order = create(:order, business: business)
        create(:checklist, order: order, business: business, kind: "intake")
      end

      expect(checklist.completion_percentage).to eq(0)
    end
  end
end
