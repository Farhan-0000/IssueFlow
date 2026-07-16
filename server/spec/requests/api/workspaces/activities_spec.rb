require "rails_helper"

RSpec.describe "Activities API", type: :request do
  let(:admin) { User.create!(name: "Admin", email: "admin@example.com", password: "secret") }
  let(:member) { User.create!(name: "Member", email: "member@example.com", password: "secret") }
  let!(:outsider) { User.create!(name: "Outsider", email: "out@example.com", password: "secret") }

  let(:workspace) { Workspace.create!(name: "Engineering", slug: "eng") }
  let(:other_workspace) { Workspace.create!(name: "Secret", slug: "secret") }
  let(:project) { Project.create!(name: "API Service", key: "API", workspace: workspace) }

  let!(:issue) { Issue.create!(title: "Test issue", reporter: admin, project: project) }

  before do
    Membership.create!(user: admin, workspace: workspace, role: :admin)
    Membership.create!(user: member, workspace: workspace, role: :member)
    Membership.create!(user: outsider, workspace: other_workspace, role: :admin)
  end

  def login(u)
    post "/api/auth/login", params: { email: u.email, password: "secret" }
  end

  describe "GET /api/workspaces/:id/projects/:pid/issues/:iid/activities" do
    it "returns activities for an issue" do
      ActivityEvent.create!(actor: admin, issue: issue, event_type: "issue_created",
        metadata: { "title" => "Test issue" })

      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue.id}/activities"

      expect(response).to have_http_status(:ok)
      events = response.parsed_body["activities"]
      expect(events.size).to eq(1)
      expect(events[0]["event_type"]).to eq("issue_created")
    end

    it "includes actor info" do
      ActivityEvent.create!(actor: admin, issue: issue, event_type: "issue_created",
        metadata: {})

      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue.id}/activities"

      event = response.parsed_body["activities"][0]
      expect(event["actor"]).to include("id" => admin.id, "name" => admin.name)
    end

    it "returns events in reverse chronological order" do
      older = ActivityEvent.create!(actor: admin, issue: issue, event_type: "issue_created",
        metadata: {}, created_at: 2.days.ago)
      newer = ActivityEvent.create!(actor: admin, issue: issue, event_type: "status_changed",
        metadata: {}, created_at: 1.day.ago)

      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue.id}/activities"

      events = response.parsed_body["activities"]
      expect(events[0]["id"]).to eq(newer.id)
      expect(events[1]["id"]).to eq(older.id)
    end

    it "returns empty array for issue with no activity" do
      login(admin)
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue.id}/activities"

      expect(response.parsed_body["activities"]).to be_empty
    end

    it "logs issue_created when creating an issue" do
      login(admin)
      expect {
        post "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues",
          params: { title: "Activity test", priority: "medium" }
      }.to change(ActivityEvent, :count).by(1)

      event = ActivityEvent.last
      expect(event.event_type).to eq("issue_created")
      expect(event.actor).to eq(admin)
    end

    it "logs status_changed when updating status" do
      login(admin)
      expect {
        patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue.id}",
          params: { status: "done" }
      }.to change(ActivityEvent, :count).by(1)

      event = ActivityEvent.last
      expect(event.event_type).to eq("status_changed")
      expect(event.metadata).to include("from" => "backlog", "to" => "done")
    end

    it "logs multiple changes in a single update" do
      login(admin)
      expect {
        patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue.id}",
          params: { status: "done", priority: "urgent" }
      }.to change(ActivityEvent, :count).by(2)

      types = ActivityEvent.last(2).map(&:event_type)
      expect(types).to contain_exactly("status_changed", "priority_changed")
    end

    it "logs assignee change with names" do
      login(admin)
      patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue.id}",
        params: { assignee_id: admin.id }

      event = ActivityEvent.last
      expect(event.event_type).to eq("assignee_id_changed")
      expect(event.metadata).to include("from_name" => nil, "to_name" => admin.name)
    end

    it "does not create activity for unchanged fields" do
      login(admin)
      expect {
        patch "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue.id}",
          params: { title: "Test issue" }
      }.not_to change(ActivityEvent, :count)
    end

    it "requires authentication" do
      get "/api/workspaces/#{workspace.id}/projects/#{project.id}/issues/#{issue.id}/activities"
      expect(response).to have_http_status(:unauthorized)
    end

    it "enforces workspace isolation" do
      login(admin)
      other_project = Project.create!(name: "Other", key: "OTH", workspace: other_workspace)
      other_issue = Issue.create!(title: "Other issue", reporter: admin, project: other_project)

      get "/api/workspaces/#{other_workspace.id}/projects/#{other_project.id}/issues/#{other_issue.id}/activities"
      expect(response).to have_http_status(:forbidden)
    end
  end
end
