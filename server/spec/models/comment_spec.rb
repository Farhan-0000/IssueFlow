require "rails_helper"

RSpec.describe Comment, type: :model do
  let(:user) { User.create!(name: "U", email: "u@example.com", password: "p") }
  let(:workspace) { Workspace.create!(name: "WS", slug: "ws") }
  let(:project) { Project.create!(name: "P", key: "P", workspace: workspace) }
  let(:issue) { Issue.create!(title: "Issue", reporter: user, project: project) }

  describe "validations" do
    it "requires a body" do
      comment = Comment.new(body: nil, issue: issue, author: user)
      expect(comment).not_to be_valid
      expect(comment.errors[:body]).to include("can't be blank")
    end
  end

  describe "associations" do
    it "belongs to an issue" do
      expect(Comment.reflect_on_association(:issue).macro).to eq(:belongs_to)
    end

    it "belongs to an author" do
      assoc = Comment.reflect_on_association(:author)
      expect(assoc.macro).to eq(:belongs_to)
    end

    it "creates a valid comment" do
      comment = Comment.create!(body: "Nice work!", issue: issue, author: user)
      expect(comment).to be_persisted
      expect(comment.body).to eq("Nice work!")
    end
  end
end
