module Api
  module Workspaces
    class CommentsController < ApplicationController
      include WorkspaceAuthorization

      before_action :require_authentication
      before_action :set_workspace
      before_action :set_project

      def index
        issue = find_issue
        return unless issue

        comments = issue.comments.includes(:author).order(created_at: :asc)
        render json: { comments: comments.map { |c| comment_response(c) } }
      end

      def create
        return unless authorize_workspace_action(workspace: @workspace, action: :comment)

        issue = find_issue
        return unless issue

        comment = issue.comments.new(author: Current.user, body: params[:body])

        Issue.transaction do
          comment.save!
          ActivityTracker.new(issue, Current.user).track_comment_added(comment)
        end

        render json: { comment: comment_response(comment) }, status: :created
      rescue ActiveRecord::RecordInvalid
        render json: { errors: comment.errors.full_messages }, status: :unprocessable_content
      end

      def update
        comment = find_comment
        return unless comment
        return unless authorize_comment_owner(comment)

        unless comment.update(body: params[:body])
          render json: { errors: comment.errors.full_messages }, status: :unprocessable_content
          return
        end

        render json: { comment: comment_response(comment) }
      end

      def destroy
        comment = find_comment
        return unless comment
        return unless authorize_comment_owner(comment)

        comment.destroy!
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

      def find_comment
        issue = find_issue
        return nil unless issue

        comment = issue.comments.find_by(id: params[:id])
        unless comment
          render json: { error: "Comment not found" }, status: :not_found
          return nil
        end
        comment
      end

      def authorize_comment_owner(comment)
        unless comment.author_id == Current.user.id
          render json: { error: "You can only edit your own comments" }, status: :forbidden
          return false
        end
        true
      end

      def comment_response(comment)
        {
          id: comment.id,
          body: comment.body,
          author: { id: comment.author.id, name: comment.author.name, email: comment.author.email },
          issue_id: comment.issue_id,
          created_at: comment.created_at,
          updated_at: comment.updated_at
        }
      end
    end
  end
end
