require "rails_helper"

RSpec.describe "Workspaces API", type: :request do
  let(:user) { User.create!(name: "Alice", email: "alice@example.com", password: "secret123") }
  let(:other_user) { User.create!(name: "Bob", email: "bob@example.com", password: "secret123") }

  def login(u = user)
    post "/api/auth/login", params: { email: u.email, password: "secret123" }
  end

  describe "GET /api/workspaces" do
    it "lists workspaces the user belongs to" do
      ws = Workspace.create!(name: "Engineering", slug: "eng")
      Membership.create!(user: user, workspace: ws, role: :admin)

      login
      get "/api/workspaces"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["workspaces"].size).to eq(1)
      expect(response.parsed_body["workspaces"][0]["name"]).to eq("Engineering")
    end

    it "excludes workspaces the user does not belong to" do
      Workspace.create!(name: "Secret", slug: "secret")
      login
      get "/api/workspaces"
      expect(response.parsed_body["workspaces"]).to be_empty
    end

    it "returns 401 when not authenticated" do
      get "/api/workspaces"
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /api/workspaces/:id" do
    it "shows workspace details for a member" do
      ws = Workspace.create!(name: "Engineering", slug: "eng")
      Membership.create!(user: user, workspace: ws, role: :admin)

      login
      get "/api/workspaces/#{ws.id}"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["workspace"]["name"]).to eq("Engineering")
      expect(response.parsed_body["workspace"]["role"]).to eq("admin")
    end

    it "returns 403 for non-members" do
      ws = Workspace.create!(name: "Secret", slug: "secret")
      login
      get "/api/workspaces/#{ws.id}"
      expect(response).to have_http_status(:forbidden)
    end

    it "returns 404 for non-existent workspace" do
      login
      get "/api/workspaces/99999"
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /api/workspaces" do
    it "creates a workspace and auto-adds creator as admin" do
      login
      expect {
        post "/api/workspaces", params: { name: "New Workspace", slug: "new-ws" }
      }.to change(Workspace, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body["workspace"]["name"]).to eq("New Workspace")
      expect(response.parsed_body["workspace"]["role"]).to eq("admin")

      ws = Workspace.last
      expect(ws.memberships.count).to eq(1)
      expect(ws.memberships.first.user).to eq(user)
      expect(ws.memberships.first.role).to eq("admin")
    end

    it "auto-generates slug from name" do
      login
      post "/api/workspaces", params: { name: "My New Workspace" }

      expect(response).to have_http_status(:created)
      expect(response.parsed_body["workspace"]["slug"]).to eq("my-new-workspace")
    end

    it "returns validation errors" do
      login
      post "/api/workspaces", params: { name: "" }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body["errors"]).to be_present
    end
  end

  describe "PATCH /api/workspaces/:id" do
    it "updates workspace name as admin" do
      ws = Workspace.create!(name: "Eng", slug: "eng")
      Membership.create!(user: user, workspace: ws, role: :admin)

      login
      patch "/api/workspaces/#{ws.id}", params: { name: "Engineering" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["workspace"]["name"]).to eq("Engineering")
    end

    it "forbids updates by non-admin members" do
      ws = Workspace.create!(name: "Eng", slug: "eng")
      Membership.create!(user: user, workspace: ws, role: :member)

      login
      patch "/api/workspaces/#{ws.id}", params: { name: "Hacked" }

      expect(response).to have_http_status(:forbidden)
    end

    it "forbids updates by viewers" do
      ws = Workspace.create!(name: "Eng", slug: "eng")
      Membership.create!(user: user, workspace: ws, role: :viewer)

      login
      patch "/api/workspaces/#{ws.id}", params: { name: "Hacked" }

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "DELETE /api/workspaces/:id" do
    it "deletes workspace as admin" do
      ws = Workspace.create!(name: "Eng", slug: "eng")
      Membership.create!(user: user, workspace: ws, role: :admin)

      login
      expect {
        delete "/api/workspaces/#{ws.id}"
      }.to change(Workspace, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "forbids deletion by non-admins" do
      ws = Workspace.create!(name: "Eng", slug: "eng")
      Membership.create!(user: user, workspace: ws, role: :member)

      login
      delete "/api/workspaces/#{ws.id}"
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "workspace isolation" do
    it "prevents access to another user's workspace" do
      ws = Workspace.create!(name: "Bobs Space", slug: "bobs")
      Membership.create!(user: other_user, workspace: ws, role: :admin)

      login
      get "/api/workspaces/#{ws.id}"
      expect(response).to have_http_status(:forbidden)

      patch "/api/workspaces/#{ws.id}", params: { name: "Hacked" }
      expect(response).to have_http_status(:forbidden)

      delete "/api/workspaces/#{ws.id}"
      expect(response).to have_http_status(:forbidden)
    end
  end
end
