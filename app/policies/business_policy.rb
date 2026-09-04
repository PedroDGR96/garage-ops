class BusinessPolicy < ApplicationPolicy
  # Stub methods for edit? and update?
  def edit?
    owner?
  end

  # Stub methods for edit? and update?
  def update?
    owner?
  end
end
