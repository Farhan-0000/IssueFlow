module Api
  class WorkspacesController < ApplicationController
    include WorkspaceAuthorization

    before_action :require_authentication

    def index
      workspaces = Current.user.workspaces.includes(:memberships)
      render json: { workspaces: workspaces.map { |ws| workspace_response(ws) } }
    end

    def show
      workspace = find_workspace
      return unless workspace

      render json: { workspace: workspace_response(workspace) }
    end

    def create
      workspace = nil
      ActiveRecord::Base.transaction do
        slug = params[:slug].presence || params[:name].to_s.parameterize
        workspace = Workspace.new(name: params[:name], slug: slug)

        unless workspace.save
          render json: { errors: workspace.errors.full_messages }, status: :unprocessable_entity
          raise ActiveRecord::Rollback
        end

        workspace.memberships.create!(user: Current.user, role: :admin)
      end

      return if workspace.nil? || workspace.errors.any?

      render json: { workspace: workspace_response(workspace) }, status: :created
    end

    def update
      workspace = find_workspace
      return unless workspace
      return unless authorize_workspace_action(workspace: workspace, action: :manage_workspace)

      if workspace.update(update_params)
        render json: { workspace: workspace_response(workspace) }
      else
        render json: { errors: workspace.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def destroy
      workspace = find_workspace
      return unless workspace
      return unless authorize_workspace_action(workspace: workspace, action: :manage_workspace)

      workspace.destroy!
      head :no_content
    end

    private

    def find_workspace
      workspace = Workspace.includes(:memberships).find_by(id: params[:id])
      unless workspace
        render json: { error: "Workspace not found" }, status: :not_found
        return nil
      end

      return nil unless require_workspace_membership(workspace: workspace)

      workspace
    end

    def update_params
      params.permit(:name, :slug)
    end

    def workspace_response(workspace)
      membership = workspace.memberships.find { |m| m.user_id == Current.user.id }
      {
        id: workspace.id,
        name: workspace.name,
        slug: workspace.slug,
        role: membership&.role,
        created_at: workspace.created_at,
        updated_at: workspace.updated_at
      }
    end
  end
end
