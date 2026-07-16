module Api
  class HealthController < ApplicationController
    skip_before_action :authenticate_user, only: :show

    def show
      render json: {
        status: "ok",
        timestamp: Time.current.iso8601,
        database: database_connected?
      }
    end

    private

    def database_connected?
      ActiveRecord::Base.connection.execute("SELECT 1")
      true
    rescue StandardError
      false
    end
  end
end
