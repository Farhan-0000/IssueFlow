require "rails_helper"

RSpec.describe ActivityEvent, type: :model do
  let(:user) { User.create!(name: "U", email: "u@example.com", password: "p") }
  let(:workspace) { Workspace.create!(name: "WS", slug: "ws") }
  let(:project) { Project.create!(name: "P", key: "P", workspace: workspace) }
  let(:issue) { Issue.create!(title: "Issue", reporter: user, project: project) }

  describe "validations" do
    it "requires an event_type" do
      event = ActivityEvent.new(actor: user, issue: issue, event_type: nil)
      expect(event).not_to be_valid
      expect(event.errors[:event_type]).to include("can't be blank")
    end
  end

  describe "associations" do
    it "belongs to an actor" do
      assoc = ActivityEvent.reflect_on_association(:actor)
      expect(assoc.macro).to eq(:belongs_to)
    end

    it "belongs to an issue" do
      expect(ActivityEvent.reflect_on_association(:issue).macro).to eq(:belongs_to)
    end
  end

  describe "metadata" do
    it "stores JSONB metadata" do
      event = ActivityEvent.create!(
        actor: user,
        issue: issue,
        event_type: "status_changed",
        metadata: { "from" => "backlog", "to" => "in_progress" }
      )
      expect(event.metadata).to eq({ "from" => "backlog", "to" => "in_progress" })
    end

    it "defaults metadata to empty hash" do
      event = ActivityEvent.create!(actor: user, issue: issue, event_type: "issue_created")
      expect(event.metadata).to eq({})
    end
  end
end
