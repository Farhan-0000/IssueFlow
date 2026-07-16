module Api
  module Workspaces
    class LabelsController < ApplicationController
      include WorkspaceAuthorization

      before_action :require_authentication
      before_action :set_workspace

      def index
        labels = @workspace.labels.order(:name)
        render json: { labels: labels.map { |l| { id: l.id, name: l.name, color: l.color } } }
      end

      def create
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_issues)

        label = @workspace.labels.new(create_params)
        if label.save
          render json: { label: { id: label.id, name: label.name, color: label.color } }, status: :created
        else
          render json: { errors: label.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_issues)

        label = find_label
        return unless label

        if label.update(update_params)
          render json: { label: { id: label.id, name: label.name, color: label.color } }
        else
          render json: { errors: label.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_issues)

        label = find_label
        return unless label

        label.destroy!
        head :no_content
      end

      private

      def set_workspace
        @workspace = Workspace.find_by(id: params[:workspace_id])
        unless @workspace
          render json: { error: "Workspace not found" }, status: :not_found
          return
        end

        nil unless require_workspace_membership(workspace: @workspace)
      end

      def find_label
        label = @workspace.labels.find_by(id: params[:id])
        unless label
          render json: { error: "Label not found" }, status: :not_found
          return nil
        end
        label
      end

      def create_params
        params.permit(:name, :color)
      end

      def update_params
        params.permit(:name, :color)
      end
    end
  end
end
