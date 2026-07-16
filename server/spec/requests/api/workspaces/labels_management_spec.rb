require "rails_helper"

RSpec.describe "Labels Management API", type: :request do
  let(:admin) { User.create!(name: "Admin", email: "admin@example.com", password: "secret") }
  let(:member) { User.create!(name: "Member", email: "member@example.com", password: "secret") }
  let(:viewer) { User.create!(name: "Viewer", email: "viewer@example.com", password: "secret") }
  let!(:outsider) { User.create!(name: "Outsider", email: "out@example.com", password: "secret") }

  let(:workspace) { Workspace.create!(name: "Engineering", slug: "eng") }
  let(:other_workspace) { Workspace.create!(name: "Secret", slug: "secret") }

  let!(:existing_label) { Label.create!(name: "bug", color: "#e53e3e", workspace: workspace) }
  let!(:other_label) { Label.create!(name: "feature", color: "#38a169", workspace: other_workspace) }

  before do
    Membership.create!(user: admin, workspace: workspace, role: :admin)
    Membership.create!(user: member, workspace: workspace, role: :member)
    Membership.create!(user: viewer, workspace: workspace, role: :viewer)
  end

  def login(u)
    post "/api/auth/login", params: { email: u.email, password: "secret" }
  end

  describe "POST /api/workspaces/:id/labels" do
    it "creates a label as admin" do
      login(admin)
      expect {
        post "/api/workspaces/#{workspace.id}/labels",
          params: { name: "docs", color: "#d69e2e" }
      }.to change(Label, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body["label"]["name"]).to eq("docs")
    end

    it "creates a label as member" do
      login(member)
      expect {
        post "/api/workspaces/#{workspace.id}/labels",
          params: { name: "docs", color: "#d69e2e" }
      }.to change(Label, :count).by(1)

      expect(response).to have_http_status(:created)
    end

    it "forbids creation by viewers" do
      login(viewer)
      post "/api/workspaces/#{workspace.id}/labels",
        params: { name: "docs", color: "#d69e2e" }

      expect(response).to have_http_status(:forbidden)
    end

    it "requires name" do
      login(admin)
      post "/api/workspaces/#{workspace.id}/labels",
        params: { color: "#d69e2e" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["errors"]).to be_present
    end

    it "enforces uniqueness within workspace" do
      login(admin)
      post "/api/workspaces/#{workspace.id}/labels",
        params: { name: "bug", color: "#d69e2e" }

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "requires authentication" do
      post "/api/workspaces/#{workspace.id}/labels",
        params: { name: "docs", color: "#d69e2e" }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "PATCH /api/workspaces/:id/labels/:id" do
    it "updates a label name" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/labels/#{existing_label.id}",
        params: { name: "bugfix" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["label"]["name"]).to eq("bugfix")
    end

    it "updates a label color" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/labels/#{existing_label.id}",
        params: { color: "#000000" }

      expect(response.parsed_body["label"]["color"]).to eq("#000000")
    end

    it "allows members to update" do
      login(member)
      patch "/api/workspaces/#{workspace.id}/labels/#{existing_label.id}",
        params: { name: "bugfix" }

      expect(response).to have_http_status(:ok)
    end

    it "forbids viewers from updating" do
      login(viewer)
      patch "/api/workspaces/#{workspace.id}/labels/#{existing_label.id}",
        params: { name: "hacked" }

      expect(response).to have_http_status(:forbidden)
    end

    it "returns 404 for non-existent label" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/labels/99999",
        params: { name: "test" }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "DELETE /api/workspaces/:id/labels/:id" do
    it "deletes a label as admin" do
      login(admin)
      expect {
        delete "/api/workspaces/#{workspace.id}/labels/#{existing_label.id}"
      }.to change(Label, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "deletes a label as member" do
      login(member)
      expect {
        delete "/api/workspaces/#{workspace.id}/labels/#{existing_label.id}"
      }.to change(Label, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "forbids deletion by viewers" do
      login(viewer)
      delete "/api/workspaces/#{workspace.id}/labels/#{existing_label.id}"

      expect(response).to have_http_status(:forbidden)
    end

    it "prevents deleting labels from other workspaces" do
      login(admin)
      delete "/api/workspaces/#{workspace.id}/labels/#{other_label.id}"

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "workspace isolation for index" do
    it "only shows labels from the requested workspace" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/labels"

      label_names = response.parsed_body["labels"].map { |l| l["name"] }
      expect(label_names).to contain_exactly("bug")
    end
  end
end
