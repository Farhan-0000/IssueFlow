require "rails_helper"

RSpec.describe Membership, type: :model do
  let(:user) { User.create!(name: "U", email: "u@example.com", password: "p") }
  let(:workspace) { Workspace.create!(name: "WS", slug: "ws") }

  describe "validations" do
    it "prevents duplicate memberships in the same workspace" do
      Membership.create!(user: user, workspace: workspace, role: :member)
      dup = Membership.new(user: user, workspace: workspace, role: :admin)
      expect(dup).not_to be_valid
      expect(dup.errors[:user_id]).to include("already a member of this workspace")
    end

    it "allows the same user in different workspaces" do
      other_ws = Workspace.create!(name: "Other", slug: "other")
      Membership.create!(user: user, workspace: workspace, role: :member)
      m2 = Membership.new(user: user, workspace: other_ws, role: :admin)
      expect(m2).to be_valid
    end
  end

  describe "enums" do
    it "defines admin role as 0" do
      expect(Membership.roles[:admin]).to eq(0)
    end

    it "defines member role as 1" do
      expect(Membership.roles[:member]).to eq(1)
    end

    it "defines viewer role as 2" do
      expect(Membership.roles[:viewer]).to eq(2)
    end

    it "defaults to member" do
      m = Membership.create!(user: user, workspace: workspace)
      expect(m.role).to eq("member")
    end

    it "accepts valid roles" do
      m = Membership.create!(user: user, workspace: workspace, role: :viewer)
      expect(m).to be_viewer
    end
  end

  describe "associations" do
    it "belongs to user" do
      expect(Membership.reflect_on_association(:user).macro).to eq(:belongs_to)
    end

    it "belongs to workspace" do
      expect(Membership.reflect_on_association(:workspace).macro).to eq(:belongs_to)
    end
  end
end
