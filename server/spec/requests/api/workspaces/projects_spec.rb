require "rails_helper"

RSpec.describe "Workspace Projects API", type: :request do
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

  let!(:project) do
    Project.create!(name: "API Service", key: "API", description: "The API", workspace: workspace)
  end

  describe "GET /api/workspaces/:workspace_id/projects" do
    it "lists projects for workspace members" do
      login(member)
      get "/api/workspaces/#{workspace.id}/projects"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["projects"].size).to eq(1)
      expect(response.parsed_body["projects"][0]["name"]).to eq("API Service")
    end

    it "returns 403 for non-members" do
      login(outsider)
      get "/api/workspaces/#{workspace.id}/projects"
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "GET /api/workspaces/:workspace_id/projects/:id" do
    it "shows project details" do
      login(member)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["project"]["key"]).to eq("API")
    end

    it "returns 404 for non-existent project" do
      login(member)
      get "/api/workspaces/#{workspace.id}/projects/99999"
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /api/workspaces/:workspace_id/projects" do
    it "creates a project as admin" do
      login(admin)
      expect {
        post "/api/workspaces/#{workspace.id}/projects", params: { name: "Mobile App", key: "MOB", description: "App" }
      }.to change(Project, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body["project"]["name"]).to eq("Mobile App")
      expect(response.parsed_body["project"]["key"]).to eq("MOB")
    end

    it "creates a project as member" do
      login(member)
      expect {
        post "/api/workspaces/#{workspace.id}/projects", params: { name: "Mobile App", key: "MOB" }
      }.to change(Project, :count).by(1)

      expect(response).to have_http_status(:created)
    end

    it "forbids project creation by viewers" do
      login(viewer)
      post "/api/workspaces/#{workspace.id}/projects", params: { name: "Mobile App", key: "MOB" }
      expect(response).to have_http_status(:forbidden)
    end

    it "returns validation errors" do
      login(admin)
      post "/api/workspaces/#{workspace.id}/projects", params: { name: "", key: "" }
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH /api/workspaces/:workspace_id/projects/:id" do
    it "updates a project as admin" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}", params: { name: "Updated" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["project"]["name"]).to eq("Updated")
    end

    it "updates a project as member" do
      login(member)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}", params: { name: "Updated" }

      expect(response).to have_http_status(:ok)
    end

    it "forbids updates by viewers" do
      login(viewer)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}", params: { name: "Hacked" }
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "DELETE /api/workspaces/:workspace_id/projects/:id" do
    it "deletes a project as admin" do
      login(admin)
      expect {
        delete "/api/workspaces/#{workspace.id}/projects/#{project.id}"
      }.to change(Project, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "deletes a project as member" do
      login(member)
      expect {
        delete "/api/workspaces/#{workspace.id}/projects/#{project.id}"
      }.to change(Project, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "forbids deletion by viewers" do
      login(viewer)
      delete "/api/workspaces/#{workspace.id}/projects/#{project.id}"
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "unauthorized access" do
    it "requires authentication" do
      get "/api/workspaces/#{workspace.id}/projects"
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
