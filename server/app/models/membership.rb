class Membership < ApplicationRecord
  belongs_to :user
  belongs_to :workspace

  enum :role, { admin: 0, member: 1, viewer: 2 }

  validates :role, presence: true
  validates :user_id, uniqueness: { scope: :workspace_id, message: "already a member of this workspace" }
end
