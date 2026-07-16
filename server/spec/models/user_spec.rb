require "rails_helper"

RSpec.describe User, type: :model do
  describe "validations" do
    it "requires a name" do
      user = User.new(name: nil, email: "test@example.com", password: "password")
      expect(user).not_to be_valid
      expect(user.errors[:name]).to include("can't be blank")
    end

    it "requires an email" do
      user = User.new(name: "Test", email: nil, password: "password")
      expect(user).not_to be_valid
      expect(user.errors[:email]).to include("can't be blank")
    end

    it "requires a unique email" do
      User.create!(name: "Alice", email: "alice@example.com", password: "password")
      user = User.new(name: "Bob", email: "alice@example.com", password: "password")
      expect(user).not_to be_valid
      expect(user.errors[:email]).to include("has already been taken")
    end

    it "rejects malformed emails" do
      user = User.new(name: "Test", email: "not-an-email", password: "password")
      expect(user).not_to be_valid
      expect(user.errors[:email]).to be_present
    end

    it "normalizes email before validation" do
      user = User.create!(name: "Alice", email: "  Alice@Example.COM  ", password: "password")
      expect(user.email).to eq("alice@example.com")
    end
  end

  describe "associations" do
    it "destroys memberships on user destroy" do
      user = User.create!(name: "Test", email: "test@example.com", password: "password")
      workspace = Workspace.create!(name: "WS", slug: "ws")
      Membership.create!(user: user, workspace: workspace, role: :member)
      expect { user.destroy }.to change(Membership, :count).from(1).to(0)
    end

    it "nullifies assignee references on user destroy" do
      assignee = User.create!(name: "Assignee", email: "assignee@example.com", password: "password")
      reporter = User.create!(name: "Reporter", email: "reporter@example.com", password: "password")
      project = Project.create!(name: "P", key: "P", workspace: Workspace.create!(name: "WS", slug: "ws"))
      issue = Issue.create!(title: "Issue", reporter: reporter, assignee: assignee, project: project)
      assignee.destroy
      expect(issue.reload.assignee_id).to be_nil
    end
  end

  describe "authentication" do
    it "authenticates with correct password" do
      user = User.create!(name: "Test", email: "test@example.com", password: "secret123")
      expect(user.authenticate("secret123")).to be_truthy
      expect(user.authenticate("wrong")).to be_falsey
    end
  end
end
