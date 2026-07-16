module Api
  module Workspaces
    class MembersController < ApplicationController
      include WorkspaceAuthorization

      before_action :require_authentication
      before_action :set_workspace

      def index
        members = @workspace.memberships.includes(:user)
        render json: { members: members.map { |m| member_response(m) } }
      end

      def create
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_members)

        user = User.find_by(email: params[:email]&.strip&.downcase)
        unless user
          render json: { error: "User not found with that email" }, status: :not_found
          return
        end

        membership = @workspace.memberships.new(user: user, role: params[:role] || :member)

        if membership.save
          render json: { member: member_response(membership) }, status: :created
        else
          render json: { errors: membership.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def update
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_members)

        membership = @workspace.memberships.find_by(id: params[:id])
        unless membership
          render json: { error: "Member not found" }, status: :not_found
          return
        end

        if membership.user_id == Current.user.id
          render json: { error: "Cannot change your own role" }, status: :unprocessable_entity
          return
        end

        if membership.update(role: params[:role])
          render json: { member: member_response(membership) }
        else
          render json: { errors: membership.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def destroy
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_members)

        membership = @workspace.memberships.find_by(id: params[:id])
        unless membership
          render json: { error: "Member not found" }, status: :not_found
          return
        end

        if membership.user_id == Current.user.id
          render json: { error: "Cannot remove yourself" }, status: :unprocessable_entity
          return
        end

        membership.destroy!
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

      def member_response(membership)
        {
          id: membership.id,
          user_id: membership.user_id,
          name: membership.user.name,
          email: membership.user.email,
          role: membership.role,
          created_at: membership.created_at
        }
      end
    end
  end
end
