require "rails_helper"

RSpec.describe Project, type: :model do
  let(:workspace) { Workspace.create!(name: "WS", slug: "ws") }

  describe "validations" do
    it "requires a name" do
      project = Project.new(name: nil, key: "P", workspace: workspace)
      expect(project).not_to be_valid
    end

    it "requires a key" do
      project = Project.new(name: "Proj", key: nil, workspace: workspace)
      expect(project).not_to be_valid
    end

    it "requires a unique key within the same workspace" do
      Project.create!(name: "Engineering", key: "ENG", workspace: workspace)
      dup = Project.new(name: "Other", key: "ENG", workspace: workspace)
      expect(dup).not_to be_valid
      expect(dup.errors[:key]).to include("already taken in this workspace")
    end

    it "allows the same key in different workspaces" do
      other_ws = Workspace.create!(name: "Other", slug: "other")
      Project.create!(name: "Engineering", key: "ENG", workspace: workspace)
      p2 = Project.new(name: "Engineering 2", key: "ENG", workspace: other_ws)
      expect(p2).to be_valid
    end

    it "rejects keys with lowercase letters" do
      project = Project.new(name: "Test", key: "eng", workspace: workspace)
      expect(project).not_to be_valid
    end

    it "accepts valid uppercase keys" do
      project = Project.new(name: "Test", key: "ENG123", workspace: workspace)
      expect(project).to be_valid
    end
  end

  describe "associations" do
    it "destroys dependent issues" do
      project = Project.create!(name: "P", key: "P", workspace: workspace)
      admin = User.create!(name: "A", email: "a@example.com", password: "p")
      Issue.create!(title: "Issue", reporter: admin, project: project)
      expect { project.destroy }.to change(Issue, :count).by(-1)
    end
  end
end
