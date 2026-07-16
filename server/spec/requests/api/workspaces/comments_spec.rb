require "rails_helper"

RSpec.describe "Comments API", type: :request do
  let(:admin) { User.create!(name: "Admin", email: "admin@example.com", password: "secret") }
  let(:member) { User.create!(name: "Member", email: "member@example.com", password: "secret") }
  let(:viewer) { User.create!(name: "Viewer", email: "viewer@example.com", password: "secret") }
  let!(:outsider) { User.create!(name: "Outsider", email: "out@example.com", password: "secret") }

  let(:workspace) { Workspace.create!(name: "Engineering", slug: "eng") }
  let(:other_workspace) { Workspace.create!(name: "Secret", slug: "secret") }
  let(:project) { Project.create!(name: "API Service", key: "API", workspace: workspace) }
  let(:other_project) { Project.create!(name: "Other", key: "OTH", workspace: other_workspace) }

  let!(:issue) { Issue.create!(title: "Test issue", reporter: admin, project: project) }
  let!(:issue_no_comments) { Issue.create!(title: "No comments", reporter: admin, project: project) }
  let!(:other_issue) { Issue.create!(title: "Other issue", reporter: admin, project: other_project) }

  let!(:existing_comment) do
    Comment.create!(body: "Original comment", author: admin, issue: issue)
  end

  before do
    Membership.create!(user: admin, workspace: workspace, role: :admin)
    Membership.create!(user: member, workspace: workspace, role: :member)
    Membership.create!(user: viewer, workspace: workspace, role: :viewer)
  end

  def login(u)
    post "/api/auth/login", params: { email: u.email, password: "secret" }
  end

  def comment_url(ws_id, proj_id, iss_id, comment_id = nil)
    base = "/api/workspaces/#{ws_id}/projects/#{proj_id}/issues/#{iss_id}/comments"
    comment_id ? "#{base}/#{comment_id}" : base
  end

  describe "GET /comments" do
    it "lists comments for an issue" do
      login(admin)
      get comment_url(workspace.id, project.id, issue.id)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["comments"].size).to eq(1)
      expect(response.parsed_body["comments"][0]["body"]).to eq("Original comment")
    end

    it "includes author info" do
      login(admin)
      get comment_url(workspace.id, project.id, issue.id)

      comment = response.parsed_body["comments"][0]
      expect(comment["author"]).to include("id" => admin.id, "name" => admin.name)
    end

    it "returns empty array for issue with no comments" do
      login(admin)
      get comment_url(workspace.id, project.id, issue_no_comments.id)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["comments"]).to eq([])
    end

    it "requires authentication" do
      get comment_url(workspace.id, project.id, issue.id)
      expect(response).to have_http_status(:unauthorized)
    end

    it "enforces workspace isolation" do
      login(admin)
      get comment_url(other_workspace.id, other_project.id, other_issue.id)
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "POST /comments" do
    it "creates a comment as admin" do
      login(admin)
      expect {
        post comment_url(workspace.id, project.id, issue.id),
          params: { body: "New comment" }
      }.to change(Comment, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body["comment"]["body"]).to eq("New comment")
    end

    it "creates a comment as member" do
      login(member)
      expect {
        post comment_url(workspace.id, project.id, issue.id),
          params: { body: "Member comment" }
      }.to change(Comment, :count).by(1)

      expect(response).to have_http_status(:created)
    end

    it "forbids comment creation by viewers" do
      login(viewer)
      post comment_url(workspace.id, project.id, issue.id),
        params: { body: "Viewer comment" }

      expect(response).to have_http_status(:forbidden)
    end

    it "requires body" do
      login(admin)
      post comment_url(workspace.id, project.id, issue.id),
        params: { body: "" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["errors"]).to be_present
    end

    it "creates an activity event" do
      login(admin)
      expect {
        post comment_url(workspace.id, project.id, issue.id),
          params: { body: "Comment with event" }
      }.to change(ActivityEvent, :count).by(1)

      event = ActivityEvent.last
      expect(event.event_type).to eq("comment_added")
      expect(event.actor).to eq(admin)
    end

    it "requires authentication" do
      post comment_url(workspace.id, project.id, issue.id),
        params: { body: "Test" }
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "PATCH /comments/:id" do
    it "edits own comment" do
      login(admin)
      patch comment_url(workspace.id, project.id, issue.id, existing_comment.id),
        params: { body: "Updated body" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["comment"]["body"]).to eq("Updated body")
    end

    it "forbids editing another user's comment" do
      login(member)
      patch comment_url(workspace.id, project.id, issue.id, existing_comment.id),
        params: { body: "Hacked" }

      expect(response).to have_http_status(:forbidden)
    end

    it "forbids editing by viewers" do
      login(viewer)
      patch comment_url(workspace.id, project.id, issue.id, existing_comment.id),
        params: { body: "Viewer hack" }

      expect(response).to have_http_status(:forbidden)
    end

    it "returns validation errors" do
      login(admin)
      patch comment_url(workspace.id, project.id, issue.id, existing_comment.id),
        params: { body: "" }

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "DELETE /comments/:id" do
    let!(:own_comment) { Comment.create!(body: "Own comment", author: member, issue: issue) }

    it "deletes own comment" do
      login(member)
      expect {
        delete comment_url(workspace.id, project.id, issue.id, own_comment.id)
      }.to change(Comment, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "forbids deleting another user's comment" do
      login(member)
      delete comment_url(workspace.id, project.id, issue.id, existing_comment.id)

      expect(response).to have_http_status(:forbidden)
    end

    it "returns 404 for non-existent comment" do
      login(admin)
      delete comment_url(workspace.id, project.id, issue.id, 99999)

      expect(response).to have_http_status(:not_found)
    end
  end
end
