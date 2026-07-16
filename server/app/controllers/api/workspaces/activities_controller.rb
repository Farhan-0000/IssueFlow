module Api
  module Workspaces
    class ActivitiesController < ApplicationController
      include WorkspaceAuthorization

      before_action :require_authentication
      before_action :set_workspace
      before_action :set_project

      def index
        issue = find_issue
        return unless issue

        events = issue.activity_events.includes(:actor).order(created_at: :desc)
        render json: { activities: events.map { |e| activity_response(e) } }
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

      def set_project
        @project = @workspace.projects.find_by(id: params[:project_id])
        return if @project

        render json: { error: "Project not found" }, status: :not_found
      end

      def find_issue
        issue = @project.issues.find_by(id: params[:issue_id])
        unless issue
          render json: { error: "Issue not found" }, status: :not_found
          return nil
        end
        issue
      end

      def activity_response(event)
        {
          id: event.id,
          event_type: event.event_type,
          actor: { id: event.actor.id, name: event.actor.name, email: event.actor.email },
          metadata: event.metadata,
          created_at: event.created_at
        }
      end
    end
  end
end
