require "rails_helper"

RSpec.describe ChecklistItem do
  let(:business) { create(:business) }

  around do |example|
    Tenancy.with_business(business) { example.run }
  end

  def within_tenant(&block)
    Tenancy.with_business(business, &block)
  end

  describe "validations" do
    it "requires category" do
      item = within_tenant do
        order = create(:order, business: business)
        checklist = create(:checklist, order: order, business: business, kind: "intake")
        build(:checklist_item, checklist: checklist, business: business, category: nil)
      end

      expect(item).not_to be_valid
      expect(item.errors[:category]).to be_present
    end

    it "requires name" do
      item = within_tenant do
        order = create(:order, business: business)
        checklist = create(:checklist, order: order, business: business, kind: "intake")
        build(:checklist_item, checklist: checklist, business: business, name: nil)
      end

      expect(item).not_to be_valid
      expect(item.errors[:name]).to be_present
    end

    it "validates name uniqueness per checklist" do
      within_tenant do
        order = create(:order, business: business)
        checklist = create(:checklist, order: order, business: business, kind: "intake")
        create(:checklist_item, checklist: checklist, business: business, name: "Test Item")
        duplicate = build(:checklist_item, checklist: checklist, business: business, name: "Test Item")

        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:name]).to be_present
      end
    end
  end

  describe "scopes" do
    it "filters by category" do
      items = within_tenant do
        order = create(:order, business: business)
        checklist = create(:checklist, order: order, business: business, kind: "intake")
        item1 = create(:checklist_item, checklist: checklist, business: business, category: "A", position: 1)
        item2 = create(:checklist_item, checklist: checklist, business: business, category: "B", position: 2)
        [ item1, item2 ]
      end

      expect(ChecklistItem.by_category("A")).to eq([ items[0] ])
    end

    it "filters checked/unchecked" do
      items = within_tenant do
        order = create(:order, business: business)
        checklist = create(:checklist, order: order, business: business, kind: "intake")
        checked = create(:checklist_item, checklist: checklist, business: business, checked: true)
        unchecked = create(:checklist_item, checklist: checklist, business: business, checked: false)
        [ checked, unchecked ]
      end

      expect(ChecklistItem.checked).to eq([ items[0] ])
      expect(ChecklistItem.unchecked).to eq([ items[1] ])
    end
  end
end
