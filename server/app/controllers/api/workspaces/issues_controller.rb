module Api
  module Workspaces
    class IssuesController < ApplicationController
      include WorkspaceAuthorization

      before_action :require_authentication
      before_action :set_workspace
      before_action :set_project

      def index
        query = IssueQuery.new(@project.issues.with_default_includes, params)
        result = query.paginated_call
        render json: {
          issues: result[:issues].map { |i| issue_response(i) },
          meta: {
            total: result[:total],
            page: result[:page],
            per_page: result[:per_page],
            pages: result[:pages]
          }
        }
      end

      def show
        issue = find_issue
        return unless issue

        render json: { issue: issue_response(issue) }
      end

      def create
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_issues)

        issue = build_issue
        return unless issue

        Issue.transaction do
          issue.save!
          set_labels(issue)
          issue.reload
          ActivityTracker.new(issue, Current.user).track_creation
        end

        issue = @project.issues.with_default_includes.find(issue.id)
        render json: { issue: issue_response(issue) }, status: :created
      rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotSaved => e
        render json: { errors: issue&.errors&.full_messages || [ e.message ] }, status: :unprocessable_content
      end

      def update
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_issues)

        issue = find_issue
        return unless issue

        old_values = capture_old_values(issue)
        old_label_ids = issue.label_ids

        return unless assign_attributes(issue)

        Issue.transaction do
          issue.save!
          set_labels(issue) if params.key?(:label_ids)
          issue.reload

          tracker = ActivityTracker.new(issue, Current.user)
          tracker.track_changes(detect_changes(old_values, issue))
          tracker.track_label_changes(old_label_ids, issue.label_ids)
        end

        issue = @project.issues.with_default_includes.find(issue.id)
        render json: { issue: issue_response(issue) }
      rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotSaved => e
        render json: { errors: issue&.errors&.full_messages || [ e.message ] }, status: :unprocessable_content
      end

      def destroy
        return unless authorize_workspace_action(workspace: @workspace, action: :manage_issues)

        issue = find_issue
        return unless issue

        issue.destroy!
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
        issue = @project.issues.with_default_includes.find_by(id: params[:id])
        unless issue
          render json: { error: "Issue not found" }, status: :not_found
          return nil
        end
        issue
      end

      def build_issue
        issue = @project.issues.new
        issue.reporter = Current.user
        assign_attributes(issue) ? issue : nil
      end

      def assign_attributes(issue)
        issue.title = params[:title] if params.key?(:title)
        issue.description = params[:description] if params.key?(:description)
        issue.assignee_id = params[:assignee_id] if params.key?(:assignee_id)
        issue.due_date = params[:due_date] if params.key?(:due_date)

        if params.key?(:status)
          return invalid_enum(:status, params[:status]) unless Issue.statuses.key?(params[:status])
          issue.status = params[:status]
        end

        if params.key?(:priority)
          return invalid_enum(:priority, params[:priority]) unless Issue.priorities.key?(params[:priority])
          issue.priority = params[:priority]
        end

        true
      end

      def invalid_enum(field, value)
        render json: { errors: [ "'#{value}' is not a valid #{field}" ] }, status: :unprocessable_content
        false
      end

      def capture_old_values(issue)
        {
          "title" => issue.title,
          "description" => issue.description,
          "status" => issue.status,
          "priority" => issue.priority,
          "assignee_id" => issue.assignee_id,
          "due_date" => issue.due_date
        }
      end

      def detect_changes(old_values, issue)
        changes = {}
        %w[title description status priority assignee_id due_date].each do |field|
          old_val = old_values[field]
          new_val = issue.send(field)
          changes[field] = [ old_val, new_val ] if old_val != new_val
        end
        changes
      end

      def create_params
        params.permit(:title, :description, :status, :priority, :assignee_id, :due_date)
      end

      def update_params
        params.permit(:title, :description, :status, :priority, :assignee_id, :due_date)
      end

      def set_labels(issue)
        ids = params[:label_ids]
        return unless ids.is_a?(Array)

        existing = Label.where(id: ids, workspace_id: @workspace.id).pluck(:id)
        issue.issue_labels.where.not(label_id: existing).destroy_all
        existing.each do |lid|
          issue.issue_labels.find_or_create_by!(label_id: lid)
        end
      end

      def issue_response(issue)
        {
          id: issue.id,
          identifier: issue.identifier,
          title: issue.title,
          description: issue.description,
          status: issue.status,
          priority: issue.priority,
          reporter: user_brief(issue.reporter),
          assignee: issue.assignee ? user_brief(issue.assignee) : nil,
          due_date: issue.due_date,
          labels: issue.labels.map { |l| { id: l.id, name: l.name, color: l.color } },
          project_id: issue.project_id,
          created_at: issue.created_at,
          updated_at: issue.updated_at
        }
      end

      def user_brief(user)
        { id: user.id, name: user.name, email: user.email }
      end
    end
  end
end
