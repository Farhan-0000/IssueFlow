class ApplicationController < ActionController::API
  include ActionController::Cookies

  before_action :authenticate_user

  private

  def authenticate_user
    Current.user = User.find_by(id: session[:user_id]) if session[:user_id]
  end

  def require_authentication
    render json: { error: "Unauthorized" }, status: :unauthorized unless Current.user
  end

  def require_no_authentication
    render json: { error: "Already authenticated" }, status: :bad_request if Current.user
  end
end
