module Api
  module Auth
    class SessionsController < ApplicationController
      def show
        if Current.user
          render json: { user: user_response(Current.user) }
        else
          render json: { error: "Not authenticated" }, status: :unauthorized
        end
      end

      def create
        user = User.find_by(email: params[:email]&.strip&.downcase)

        if user&.authenticate(params[:password])
          session[:user_id] = user.id
          render json: { user: user_response(user) }
        else
          render json: { error: "Invalid email or password" }, status: :unauthorized
        end
      end

      def destroy
        session.delete(:user_id)
        head :no_content
      end

      private

      def user_response(user)
        {
          id: user.id,
          name: user.name,
          email: user.email,
          created_at: user.created_at
        }
      end
    end
  end
end
