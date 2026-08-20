class AddForcePasswordChangeToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :force_password_change, :boolean, default: false, null: false
    execute <<-SQL.squish
      ALTER TABLE users DROP CONSTRAINT users_role_is_valid;
      ALTER TABLE users ADD CONSTRAINT users_role_is_valid
        CHECK (role::text = ANY (ARRAY['owner'::character varying::text, 'admin'::character varying::text, 'cashier'::character varying::text, 'kitchen'::character varying::text]));
    SQL
  end

  def down
    execute <<-SQL.squish
      ALTER TABLE users DROP CONSTRAINT users_role_is_valid;
      ALTER TABLE users ADD CONSTRAINT users_role_is_valid
        CHECK (role::text = ANY (ARRAY['owner'::character varying::text, 'cashier'::character varying::text, 'kitchen'::character varying::text]));
    SQL
    remove_column :users, :force_password_change
  end
end
