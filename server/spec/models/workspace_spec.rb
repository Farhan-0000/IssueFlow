require "rails_helper"

RSpec.describe Workspace, type: :model do
  describe "validations" do
    it "requires a name" do
      ws = Workspace.new(name: nil, slug: "test")
      expect(ws).not_to be_valid
      expect(ws.errors[:name]).to include("can't be blank")
    end

    it "requires a slug" do
      ws = Workspace.new(name: "Test", slug: nil)
      expect(ws).not_to be_valid
      expect(ws.errors[:slug]).to include("can't be blank")
    end

    it "requires a unique slug" do
      Workspace.create!(name: "One", slug: "same")
      ws = Workspace.new(name: "Two", slug: "same")
      expect(ws).not_to be_valid
      expect(ws.errors[:slug]).to include("has already been taken")
    end

    it "rejects slugs with invalid characters" do
      ws = Workspace.new(name: "Test", slug: "My Workspace!")
      expect(ws).not_to be_valid
      expect(ws.errors[:slug]).to be_present
    end

    it "accepts valid slugs" do
      ws = Workspace.new(name: "Test", slug: "my-workspace-123")
      expect(ws).to be_valid
    end
  end

  describe "associations" do
    it "destroys dependent projects" do
      ws = Workspace.create!(name: "Test", slug: "test")
      Project.create!(name: "P", key: "P", workspace: ws)
      expect { ws.destroy }.to change(Project, :count).by(-1)
    end

    it "destroys dependent labels" do
      ws = Workspace.create!(name: "Test", slug: "test")
      Label.create!(name: "bug", color: "#ff0000", workspace: ws)
      expect { ws.destroy }.to change(Label, :count).by(-1)
    end

    it "destroys dependent memberships" do
      ws = Workspace.create!(name: "Test", slug: "test")
      user = User.create!(name: "U", email: "u@example.com", password: "p")
      Membership.create!(user: user, workspace: ws, role: :member)
      expect { ws.destroy }.to change(Membership, :count).by(-1)
    end
  end
end
