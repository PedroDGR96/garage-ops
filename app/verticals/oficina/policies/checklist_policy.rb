class ChecklistPolicy < ApplicationPolicy
  def show?
    staff?
  end

  def update?
    staff?
  end
end
