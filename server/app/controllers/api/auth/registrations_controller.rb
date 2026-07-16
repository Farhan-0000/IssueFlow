module Api
  module Auth
    class RegistrationsController < ApplicationController
      skip_before_action :authenticate_user, only: :create

      def create
        user = User.new(registration_params)

        if user.save
          session[:user_id] = user.id
          render json: { user: user_response(user) }, status: :created
        else
          render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def registration_params
        params.permit(:name, :email, :password, :password_confirmation)
      end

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
