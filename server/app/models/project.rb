class Project < ApplicationRecord
  belongs_to :workspace
  has_many :issues, dependent: :destroy

  validates :name, presence: true
  validates :key, presence: true,
    format: { with: /\A[A-Z][A-Z0-9]*\z/, message: "only allows uppercase letters and numbers" }
  validates :key, uniqueness: { scope: :workspace_id, message: "already taken in this workspace" }
end
