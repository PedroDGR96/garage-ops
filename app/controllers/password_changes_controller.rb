class PasswordChangesController < ApplicationController
  layout "authenticated"

  before_action :authenticate_user!
  skip_after_action :verify_authorized

  def edit
  end

  def update
    if current_user.update(password_params)
      current_user.update!(force_password_change: false)
      AuditLog.record!(action: "password_changed", resource: "user", resource_id: current_user.id, actor: current_user)
      redirect_to root_path, notice: t("password_change.updated")
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def password_params
    params.require(:user).permit(:password, :password_confirmation)
  end
end
