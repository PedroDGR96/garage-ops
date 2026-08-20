class AuthenticatedController < ApplicationController
  layout "authenticated"

  before_action :authenticate_user!
  before_action :set_current_business

  private

  def set_current_business
    Current.business = current_user&.business
  end
end
