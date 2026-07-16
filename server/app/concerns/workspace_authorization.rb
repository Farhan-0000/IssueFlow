module WorkspaceAuthorization
  PERMISSIONS = {
    admin:  %i[manage_workspace manage_members manage_projects manage_issues comment],
    member: %i[view_workspace manage_projects manage_issues comment],
    viewer: %i[view_workspace]
  }.freeze

  private

  def authorize_workspace_action(workspace:, action:)
    membership = Current.user.memberships.find_by(workspace_id: workspace.id)

    unless membership
      render json: { error: "Not a member of this workspace" }, status: :forbidden
      return false
    end

    unless PERMISSIONS[membership.role.to_sym]&.include?(action)
      render json: { error: "Insufficient permissions" }, status: :forbidden
      return false
    end

    true
  end

  def require_workspace_membership(workspace:)
    membership = Current.user.memberships.find_by(workspace_id: workspace.id)

    unless membership
      render json: { error: "Not a member of this workspace" }, status: :forbidden
      return false
    end

    membership
  end
end
