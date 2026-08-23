class RenameDeliveryVocabToServiceVisit < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      UPDATE orders SET order_type = 'service_visit' WHERE order_type = 'delivery';
      UPDATE deliveries SET status = 'in_service' WHERE status = 'out_for_delivery';
      UPDATE deliveries SET status = 'done' WHERE status = 'delivered';
    SQL
  end

  def down
    execute <<~SQL.squish
      UPDATE deliveries SET status = 'delivered' WHERE status = 'done';
      UPDATE deliveries SET status = 'out_for_delivery' WHERE status = 'in_service';
      UPDATE orders SET order_type = 'delivery' WHERE order_type = 'service_visit';
    SQL
  end
end
