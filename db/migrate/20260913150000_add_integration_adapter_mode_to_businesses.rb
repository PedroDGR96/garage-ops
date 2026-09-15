class AddIntegrationAdapterModeToBusinesses < ActiveRecord::Migration[8.1]
  def change
    add_column :businesses, :integration_adapter_mode, :string, default: "mock", null: false
  end
end
