require "rails_helper"

RSpec.describe Label, type: :model do
  let(:workspace) { Workspace.create!(name: "WS", slug: "ws") }

  describe "validations" do
    it "requires a name" do
      label = Label.new(name: nil, color: "#ff0000", workspace: workspace)
      expect(label).not_to be_valid
      expect(label.errors[:name]).to include("can't be blank")
    end

    it "requires a color" do
      label = Label.new(name: "bug", color: nil, workspace: workspace)
      expect(label).not_to be_valid
    end

    it "validates hex color format" do
      label = Label.new(name: "bug", color: "not-a-color", workspace: workspace)
      expect(label).not_to be_valid
    end

    it "requires a unique name within a workspace" do
      Label.create!(name: "bug", color: "#ff0000", workspace: workspace)
      dup = Label.new(name: "bug", color: "#00ff00", workspace: workspace)
      expect(dup).not_to be_valid
      expect(dup.errors[:name]).to include("already exists in this workspace")
    end

    it "allows the same name in different workspaces" do
      other_ws = Workspace.create!(name: "Other", slug: "other")
      Label.create!(name: "bug", color: "#ff0000", workspace: workspace)
      label2 = Label.new(name: "bug", color: "#00ff00", workspace: other_ws)
      expect(label2).to be_valid
    end
  end

  describe "associations" do
    it "has many issue_labels" do
      expect(Label.reflect_on_association(:issue_labels).macro).to eq(:has_many)
    end

    it "has many issues through issue_labels" do
      expect(Label.reflect_on_association(:issues).macro).to eq(:has_many)
    end
  end
end
