class RenameKitchenRoleToWorkshop < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      ALTER TABLE users DROP CONSTRAINT users_role_is_valid;
      UPDATE users SET role = 'workshop' WHERE role = 'kitchen';
      ALTER TABLE users ADD CONSTRAINT users_role_is_valid
        CHECK (role::text = ANY (ARRAY['owner'::character varying::text, 'admin'::character varying::text, 'cashier'::character varying::text, 'workshop'::character varying::text]));
    SQL
  end

  def down
    execute <<~SQL.squish
      ALTER TABLE users DROP CONSTRAINT users_role_is_valid;
      UPDATE users SET role = 'kitchen' WHERE role = 'workshop';
      ALTER TABLE users ADD CONSTRAINT users_role_is_valid
        CHECK (role::text = ANY (ARRAY['owner'::character varying::text, 'admin'::character varying::text, 'cashier'::character varying::text, 'kitchen'::character varying::text]));
    SQL
  end
end
