require "rails_helper"

RSpec.describe "Issues API", type: :request do
  let(:admin) { User.create!(name: "Admin", email: "admin@example.com", password: "secret") }
  let(:member) { User.create!(name: "Member", email: "member@example.com", password: "secret") }
  let(:viewer) { User.create!(name: "Viewer", email: "viewer@example.com", password: "secret") }
  let!(:outsider) { User.create!(name: "Outsider", email: "out@example.com", password: "secret") }

  let(:workspace) { Workspace.create!(name: "Engineering", slug: "eng") }
  let(:other_workspace) { Workspace.create!(name: "Secret", slug: "secret") }

  let(:project) { Project.create!(name: "API Service", key: "API", workspace: workspace) }
  let(:other_project) { Project.create!(name: "Other", key: "OTH", workspace: other_workspace) }

  let!(:bug_label) { Label.create!(name: "bug", color: "#e53e3e", workspace: workspace) }
  let!(:feature_label) { Label.create!(name: "feature", color: "#38a169", workspace: workspace) }

  before do
    Membership.create!(user: admin, workspace: workspace, role: :admin)
    Membership.create!(user: member, workspace: workspace, role: :member)
    Membership.create!(user: viewer, workspace: workspace, role: :viewer)
  end

  def login(u)
    post "/api/auth/login", params: { email: u.email, password: "secret" }
  end

  let!(:issue1) do
    Issue.create!(title: "First issue", reporter: admin, project: project, status: :todo, priority: :high,
      assignee: member, due_date: Date.tomorrow)
  end
  let!(:issue2) do
    Issue.create!(title: "Second issue", reporter: member, project: project, status: :done, priority: :low)
  end
  let!(:issue3) do
    Issue.create!(title: "Bug fix", reporter: admin, project: project, status: :in_progress, priority: :urgent,
      assignee: admin)
  end

  before do
    IssueLabel.create!(issue: issue1, label: bug_label)
    IssueLabel.create!(issue: issue1, label: feature_label)
    IssueLabel.create!(issue: issue3, label: bug_label)
  end

  describe "GET /api/workspaces/:workspace_id/projects/:project_id/issues" do
    it "lists all issues in the project" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["issues"].size).to eq(3)
    end

    it "includes pagination meta" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues"

      meta = response.parsed_body["meta"]
      expect(meta).to include("total" => 3, "page" => 1, "per_page" => 25, "pages" => 1)
    end

    it "filters by status" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?status=done"

      expect(response.parsed_body["issues"].size).to eq(1)
      expect(response.parsed_body["issues"][0]["title"]).to eq("Second issue")
    end

    it "filters by priority" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?priority=urgent"

      expect(response.parsed_body["issues"].size).to eq(1)
      expect(response.parsed_body["issues"][0]["title"]).to eq("Bug fix")
    end

    it "filters by assignee" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?assignee_id=#{member.id}"

      expect(response.parsed_body["issues"].size).to eq(1)
      expect(response.parsed_body["issues"][0]["title"]).to eq("First issue")
    end

    it "filters by label" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?label=bug"

      expect(response.parsed_body["issues"].size).to eq(2)
    end

    it "filters by multiple labels" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?label=bug,feature"

      expect(response.parsed_body["issues"].size).to eq(2)
    end

    it "searches by title" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?search=bug"

      expect(response.parsed_body["issues"].size).to eq(1)
      expect(response.parsed_body["issues"][0]["title"]).to eq("Bug fix")
    end

    it "searches by description" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?search=issue"

      expect(response.parsed_body["issues"].size).to eq(2)
    end

    it "returns empty list for no results" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?search=zzzzz"

      expect(response.parsed_body["issues"]).to be_empty
      expect(response.parsed_body["meta"]["total"]).to eq(0)
    end

    it "paginates results" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?per_page=1&page=2"

      expect(response.parsed_body["issues"].size).to eq(1)
      expect(response.parsed_body["meta"]["page"]).to eq(2)
      expect(response.parsed_body["meta"]["pages"]).to eq(3)
    end

    it "protects workspace isolation" do
      login(admin)
      get "/api/workspaces/#{other_workspace.id}/projects/#{other_project.id}/issues"
      expect(response).to have_http_status(:forbidden)
    end

    it "requires authentication" do
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues"
      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 403 for non-members" do
      login(outsider)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues"
      expect(response).to have_http_status(:forbidden)
    end

    it "returns 404 for non-existent project" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/99999/issues"
      expect(response).to have_http_status(:not_found)
    end

    it "includes issue identifiers" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues"

      issues = response.parsed_body["issues"]
      expect(issues.map { |i| i["identifier"] }).to all(match(/\AAPI-\d+\z/))
    end

    it "includes labels in response" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues"

      issue = response.parsed_body["issues"].find { |i| i["title"] == "First issue" }
      expect(issue["labels"].map { |l| l["name"] }).to contain_exactly("bug", "feature")
    end

    it "includes assignee and reporter info" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues"

      issue = response.parsed_body["issues"].find { |i| i["title"] == "First issue" }
      expect(issue["reporter"]).to include("id", "name", "email")
      expect(issue["assignee"]).to include("id", "name", "email")
    end

    it "returns null assignee for unassigned issues" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues"

      issue = response.parsed_body["issues"].find { |i| i["title"] == "Second issue" }
      expect(issue["assignee"]).to be_nil
    end

    it "returns null due_date when not set" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues"

      issue = response.parsed_body["issues"].find { |i| i["title"] == "Second issue" }
      expect(issue["due_date"]).to be_nil
    end

    it "supports sorting by priority" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues?sort=priority&order=desc"

      issues = response.parsed_body["issues"]
      priorities = issues.map { |i| i["priority"] }
      expect(priorities).to eq(%w[urgent high low])
    end

    it "returns empty for projects with no issues" do
      empty_project = Project.create!(name: "Empty", key: "EMP", workspace: workspace)
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{empty_project.id}/issues"

      expect(response.parsed_body["issues"]).to be_empty
      expect(response.parsed_body["meta"]["total"]).to eq(0)
    end
  end

  describe "GET /api/workspaces/:workspace_id/projects/:project_id/issues/:id" do
    it "shows a single issue" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["issue"]["title"]).to eq("First issue")
      expect(response.parsed_body["issue"]["identifier"]).to match(/\AAPI-\d+\z/)
    end

    it "returns 404 for non-existent issue" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/99999"
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /api/workspaces/:workspace_id/projects/:project_id/issues" do
    it "creates an issue as admin" do
      login(admin)
      expect {
        post "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues",
          params: { title: "New issue", priority: "high", label_ids: [ bug_label.id ] }
      }.to change(Issue, :count).by(1)

      expect(response).to have_http_status(:created)
      issue = response.parsed_body["issue"]
      expect(issue["title"]).to eq("New issue")
      expect(issue["reporter"]["id"]).to eq(admin.id)
      expect(issue["labels"].map { |l| l["name"] }).to eq([ "bug" ])
    end

    it "creates an issue as member" do
      login(member)
      expect {
        post "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues",
          params: { title: "Member issue", priority: "medium" }
      }.to change(Issue, :count).by(1)

      expect(response).to have_http_status(:created)
    end

    it "forbids creation by viewers" do
      login(viewer)
      post "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues",
        params: { title: "Viewer issue" }
      expect(response).to have_http_status(:forbidden)
    end

    it "generates identifier automatically" do
      login(admin)
      post "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues",
        params: { title: "New", priority: "medium" }

      issue = response.parsed_body["issue"]
      expect(issue["identifier"]).to eq("API-4")
    end

    it "returns validation errors" do
      login(admin)
      post "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues",
        params: { title: "" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["errors"]).to be_present
    end

    it "rejects invalid priority" do
      login(admin)
      post "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues",
        params: { title: "Test", priority: "invalid" }
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH /api/workspaces/:workspace_id/projects/:project_id/issues/:id" do
    it "updates an issue title" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}",
        params: { title: "Updated title" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["issue"]["title"]).to eq("Updated title")
    end

    it "updates status and priority" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}",
        params: { status: "done", priority: "urgent" }

      expect(response.parsed_body["issue"]["status"]).to eq("done")
      expect(response.parsed_body["issue"]["priority"]).to eq("urgent")
    end

    it "updates assignee" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}",
        params: { assignee_id: admin.id }

      expect(response.parsed_body["issue"]["assignee"]["id"]).to eq(admin.id)
    end

    it "removes assignee when sent as null" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}",
        params: { assignee_id: nil }

      expect(response.parsed_body["issue"]["assignee"]).to be_nil
    end

    it "updates labels" do
      other_label = Label.create!(name: "docs", color: "#d69e2e", workspace: workspace)
      login(admin)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}",
        params: { label_ids: [ other_label.id ] }

      labels = response.parsed_body["issue"]["labels"]
      expect(labels.map { |l| l["name"] }).to eq([ "docs" ])
    end

    it "updates due date" do
      date = Date.tomorrow + 1
      login(admin)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}",
        params: { due_date: date.iso8601 }

      expect(response.parsed_body["issue"]["due_date"]).to eq(date.iso8601)
    end

    it "removes due date when sent as null" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}",
        params: { due_date: nil }

      expect(response.parsed_body["issue"]["due_date"]).to be_nil
    end

    it "forbids updates by viewers" do
      login(viewer)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}",
        params: { title: "Hacked" }
      expect(response).to have_http_status(:forbidden)
    end

    it "allows updates by members" do
      login(member)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}",
        params: { title: "Member update" }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "DELETE /api/workspaces/:workspace_id/projects/:project_id/issues/:id" do
    it "deletes an issue as admin" do
      login(admin)
      expect {
        delete "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}"
      }.to change(Issue, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "deletes an issue as member" do
      login(member)
      expect {
        delete "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}"
      }.to change(Issue, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "forbids deletion by viewers" do
      login(viewer)
      delete "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue1.id}"
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "workspace isolation" do
    it "prevents access to issues in another workspace" do
      login(admin)
      get "/api/workspaces/#{other_workspace.id}/projects/#{other_project.id}/issues"
      expect(response).to have_http_status(:forbidden)
    end
  end
end
