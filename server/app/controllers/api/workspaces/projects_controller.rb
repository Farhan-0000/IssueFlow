module Api
  module Workspaces
    class ProjectsController < ApplicationController
      include WorkspaceAuthorization

      before_action :require_authentication
      before_action :set_workspace

      def index
        projects = @workspace.projects
          .left_joins(:issues)
          .select("projects.*, COUNT(issues.id) AS issues_count")
          .group(:id)
          .order(:created_at)
        render json: { projects: projects.map { |p| project_response(p) } }
      end

      def show
        project = @workspace.projects.find_by(id: params[:id])
        unless project
          render json: { error: "Project not found" }, status: :not_found
          return
        end

        render json: { project: project_response(project) }
      end

      def create
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_projects)

        project = @workspace.projects.new(create_params)

        if project.save
          render json: { project: project_response(project) }, status: :created
        else
          render json: { errors: project.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def update
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_projects)

        project = @workspace.projects.find_by(id: params[:id])
        unless project
          render json: { error: "Project not found" }, status: :not_found
          return
        end

        if project.update(update_params)
          render json: { project: project_response(project) }
        else
          render json: { errors: project.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def destroy
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_projects)

        project = @workspace.projects.find_by(id: params[:id])
        unless project
          render json: { error: "Project not found" }, status: :not_found
          return
        end

        project.destroy!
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

      def create_params
        params.permit(:name, :key, :description)
      end

      def update_params
        params.permit(:name, :key, :description)
      end

      def project_response(project)
        {
          id: project.id,
          name: project.name,
          key: project.key,
          description: project.description,
          workspace_id: project.workspace_id,
          issue_count: project.respond_to?(:issues_count) ? project.issues_count : project.issues.size,
          created_at: project.created_at,
          updated_at: project.updated_at
        }
      end
    end
  end
end
