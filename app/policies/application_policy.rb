class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  class Scope
    attr_reader :user, :scope

    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      scope.all
    end
  end

  private

  def owner?
    user.owner?
  end

  def cashier?
    user.cashier?
  end

  def workshop?
    user.workshop?
  end

  def staff?
    owner? || cashier? || workshop?
  end
end
