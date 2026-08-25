require Rails.root.join("lib/tenancy/tenant_rls")

class CreateChecklists < ActiveRecord::Migration[8.1]
  def change
    create_table :checklists, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :business, null: false, type: :uuid, foreign_key: true
      t.references :order, null: false, type: :uuid, foreign_key: true
      t.string :kind, null: false, default: "intake"
      t.boolean :completed, null: false, default: false
      t.timestamps
    end

    add_index :checklists, %i[business_id order_id kind], unique: true

    create_table :checklist_items, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :business, null: false, type: :uuid, foreign_key: true
      t.references :checklist, null: false, type: :uuid, foreign_key: true
      t.string :category, null: false
      t.string :name, null: false
      t.boolean :checked, null: false, default: false
      t.text :notes
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    add_index :checklist_items, %i[business_id checklist_id name], unique: true

    Tenancy::TenantRls.install!(self, :checklists)
    Tenancy::TenantRls.install!(self, :checklist_items)
  end
end
