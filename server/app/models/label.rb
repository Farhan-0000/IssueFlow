class Label < ApplicationRecord
  belongs_to :workspace
  has_many :issue_labels, dependent: :destroy
  has_many :issues, through: :issue_labels

  validates :name, presence: true
  validates :name, uniqueness: { scope: :workspace_id, message: "already exists in this workspace" }
  validates :color, presence: true,
    format: { with: /\A#[0-9a-fA-F]{6}\z/, message: "must be a valid hex color (e.g. #ff0000)" }
end
