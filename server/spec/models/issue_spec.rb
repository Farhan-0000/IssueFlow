require "rails_helper"

RSpec.describe Issue, type: :model do
  let(:workspace) { Workspace.create!(name: "WS", slug: "ws") }
  let(:project) { Project.create!(name: "Engineering", key: "ENG", workspace: workspace) }
  let(:reporter) { User.create!(name: "Reporter", email: "r@example.com", password: "p") }
  let(:assignee) { User.create!(name: "Assignee", email: "a@example.com", password: "p") }

  describe "validations" do
    it "requires a title" do
      issue = Issue.new(title: nil, reporter: reporter, project: project)
      expect(issue).not_to be_valid
      expect(issue.errors[:title]).to include("can't be blank")
    end

    it "requires a reporter" do
      issue = Issue.new(title: "T", reporter: nil, project: project)
      expect(issue).not_to be_valid
      expect(issue.errors[:reporter]).to include("must exist")
    end

    it "allows nil assignee" do
      issue = Issue.new(title: "T", reporter: reporter, project: project, assignee: nil)
      expect(issue).to be_valid
    end
  end

  describe "enums" do
    it "defines backlog status as 0" do
      expect(Issue.statuses[:backlog]).to eq(0)
    end

    it "defines done status as 3" do
      expect(Issue.statuses[:done]).to eq(3)
    end

    it "defines medium priority as 1" do
      expect(Issue.priorities[:medium]).to eq(1)
    end

    it "defines urgent priority as 3" do
      expect(Issue.priorities[:urgent]).to eq(3)
    end

    it "defaults to backlog status" do
      issue = Issue.create!(title: "T", reporter: reporter, project: project)
      expect(issue).to be_backlog
    end

    it "defaults to medium priority" do
      issue = Issue.create!(title: "T", reporter: reporter, project: project)
      expect(issue).to be_medium
    end
  end

  describe "identifier" do
    it "generates sequential identifiers per project" do
      i1 = Issue.create!(title: "First", reporter: reporter, project: project)
      i2 = Issue.create!(title: "Second", reporter: reporter, project: project)
      expect(i1.identifier).to eq("ENG-1")
      expect(i2.identifier).to eq("ENG-2")
    end

    it "resets sequence per project" do
      other = Project.create!(name: "Design", key: "DSN", workspace: workspace)
      i1 = Issue.create!(title: "First", reporter: reporter, project: project)
      i2 = Issue.create!(title: "Second", reporter: reporter, project: other)
      expect(i1.identifier).to eq("ENG-1")
      expect(i2.identifier).to eq("DSN-1")
    end

    it "does not reuse deleted identifiers" do
      i1 = Issue.create!(title: "First", reporter: reporter, project: project)
      i1.destroy!
      i2 = Issue.create!(title: "Second", reporter: reporter, project: project)
      expect(i2.identifier).to eq("ENG-2")
    end
  end

  describe "associations" do
    it "destroys dependent comments" do
      issue = Issue.create!(title: "T", reporter: reporter, project: project)
      Comment.create!(body: "Hello", issue: issue, author: reporter)
      expect { issue.destroy }.to change(Comment, :count).by(-1)
    end

    it "destroys dependent activity events" do
      issue = Issue.create!(title: "T", reporter: reporter, project: project)
      ActivityEvent.create!(actor: reporter, issue: issue, event_type: "issue_created", metadata: {})
      expect { issue.destroy }.to change(ActivityEvent, :count).by(-1)
    end

    it "destroys dependent label associations" do
      label = Label.create!(name: "bug", color: "#ff0000", workspace: workspace)
      issue = Issue.create!(title: "T", reporter: reporter, project: project)
      IssueLabel.create!(issue: issue, label: label)
      expect { issue.destroy }.to change(IssueLabel, :count).by(-1)
    end
  end
end
