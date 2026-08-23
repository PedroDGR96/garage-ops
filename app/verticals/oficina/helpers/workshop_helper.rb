module WorkshopHelper
  OVERDUE_THRESHOLD = 15.minutes

  # Seconds the order has been in the workshop, used for the server-rendered
  # initial prep timer. The live count-up lives in workshop_timer_controller.
  def workshop_prep_elapsed(order)
    started = order.started_at || order.created_at
    [ (Time.current - started).to_i, 0 ].max
  end

  def workshop_overdue_threshold
    OVERDUE_THRESHOLD.to_i
  end

  def workshop_overdue?(order)
    workshop_prep_elapsed(order) >= workshop_overdue_threshold
  end

  def workshop_prep_badge_class(order)
    workshop_overdue?(order) ? "badge-danger" : "badge-info"
  end

  def format_prep_time(seconds)
    "%d:%02d" % [ seconds / 60, seconds % 60 ]
  end
end
