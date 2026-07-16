require "rails_helper"

RSpec.describe "Workspace Members API", type: :request do
  let(:admin) { User.create!(name: "Admin", email: "admin@example.com", password: "secret") }
  let(:member) { User.create!(name: "Member", email: "member@example.com", password: "secret") }
  let(:viewer) { User.create!(name: "Viewer", email: "viewer@example.com", password: "secret") }
  let!(:outsider) { User.create!(name: "Outsider", email: "out@example.com", password: "secret") }
  let(:workspace) { Workspace.create!(name: "Engineering", slug: "eng") }

  before do
    Membership.create!(user: admin, workspace: workspace, role: :admin)
    Membership.create!(user: member, workspace: workspace, role: :member)
    Membership.create!(user: viewer, workspace: workspace, role: :viewer)
  end

  def login(u)
    post "/api/auth/login", params: { email: u.email, password: "secret" }
  end

  describe "GET /api/workspaces/:workspace_id/members" do
    it "lists all members for workspace members" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/members"

      expect(response).to have_http_status(:ok)
      names = response.parsed_body["members"].map { |m| m["name"] }
      expect(names).to contain_exactly("Admin", "Member", "Viewer")
    end

    it "returns 403 for non-members" do
      login(outsider)
      get "/api/workspaces/#{workspace.id}/members"
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "POST /api/workspaces/:workspace_id/members" do
    it "adds a user by email as admin" do
      login(admin)
      expect {
        post "/api/workspaces/#{workspace.id}/members", params: { email: "out@example.com", role: "member" }
      }.to change(workspace.memberships, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body["member"]["email"]).to eq("out@example.com")
      expect(response.parsed_body["member"]["role"]).to eq("member")
    end

    it "adds a user as viewer by default" do
      login(admin)
      post "/api/workspaces/#{workspace.id}/members", params: { email: "out@example.com" }

      expect(response).to have_http_status(:created)
      expect(response.parsed_body["member"]["role"]).to eq("member")
    end

    it "returns 404 for unknown email" do
      login(admin)
      post "/api/workspaces/#{workspace.id}/members", params: { email: "nobody@example.com" }
      expect(response).to have_http_status(:not_found)
    end

    it "forbids non-admin from adding members" do
      login(member)
      post "/api/workspaces/#{workspace.id}/members", params: { email: "out@example.com" }
      expect(response).to have_http_status(:forbidden)
    end

    it "forbids viewer from adding members" do
      login(viewer)
      post "/api/workspaces/#{workspace.id}/members", params: { email: "out@example.com" }
      expect(response).to have_http_status(:forbidden)
    end

    it "returns errors for duplicate membership" do
      login(admin)
      post "/api/workspaces/#{workspace.id}/members", params: { email: "member@example.com" }
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH /api/workspaces/:workspace_id/members/:id" do
    it "changes a member's role as admin" do
      target = workspace.memberships.find_by(user: member)

      login(admin)
      patch "/api/workspaces/#{workspace.id}/members/#{target.id}", params: { role: "viewer" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["member"]["role"]).to eq("viewer")
      expect(target.reload.role).to eq("viewer")
    end

    it "prevents admin from changing their own role" do
      target = workspace.memberships.find_by(user: admin)

      login(admin)
      patch "/api/workspaces/#{workspace.id}/members/#{target.id}", params: { role: "member" }

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "forbids non-admin from changing roles" do
      target = workspace.memberships.find_by(user: viewer)

      login(member)
      patch "/api/workspaces/#{workspace.id}/members/#{target.id}", params: { role: "admin" }

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "DELETE /api/workspaces/:workspace_id/members/:id" do
    it "removes a member as admin" do
      target = workspace.memberships.find_by(user: member)

      login(admin)
      expect {
        delete "/api/workspaces/#{workspace.id}/members/#{target.id}"
      }.to change(workspace.memberships, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "prevents admin from removing themselves" do
      target = workspace.memberships.find_by(user: admin)

      login(admin)
      delete "/api/workspaces/#{workspace.id}/members/#{target.id}"

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "forbids non-admin from removing members" do
      target = workspace.memberships.find_by(user: viewer)

      login(member)
      delete "/api/workspaces/#{workspace.id}/members/#{target.id}"

      expect(response).to have_http_status(:forbidden)
    end

    it "forbids viewer from removing members" do
      target = workspace.memberships.find_by(user: admin)

      login(viewer)
      delete "/api/workspaces/#{workspace.id}/members/#{target.id}"

      expect(response).to have_http_status(:forbidden)
    end
  end
end
