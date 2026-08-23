# The workshop display subscribes to its own stream (workshop_<business_id>) so
# ticket updates never collide with the orders page, which listens on the
# orders_<business_id> stream via OrderChannel.
class WorkshopChannel < ApplicationCable::Channel
  def subscribed
    stream_from WorkshopChannel.stream_name(connection.business.id)
  end

  def self.stream_name(business_id)
    "workshop_#{business_id}"
  end
end
