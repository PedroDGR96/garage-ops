# The workshop display is a staff surface: every staff role can open the queue,
# but only workshop staff and owners drive the cooking transitions (see
# OrderPolicy#start_cooking? and #mark_ready?).
class WorkshopPolicy < ApplicationPolicy
  def show?
    staff?
  end
end
