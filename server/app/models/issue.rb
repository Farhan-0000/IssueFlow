class Issue < ApplicationRecord
  belongs_to :reporter, class_name: "User"
  belongs_to :assignee, class_name: "User", optional: true
  belongs_to :project

  has_many :comments, dependent: :destroy
  has_many :issue_labels, dependent: :destroy
  has_many :labels, through: :issue_labels
  has_many :activity_events, dependent: :destroy

  enum :status, { backlog: 0, todo: 1, in_progress: 2, done: 3, cancelled: 4 }
  enum :priority, { low: 0, medium: 1, high: 2, urgent: 3 }

  validates :title, presence: true
  validates :sequence_number, presence: true,
    numericality: { only_integer: true, greater_than: 0 }
  validates :sequence_number, uniqueness: { scope: :project_id }

  before_validation :assign_sequence_number, on: :create

  scope :with_default_includes, -> { includes(:reporter, :assignee, :labels, :project) }

  def identifier
    "#{project.key}-#{sequence_number}"
  end

  private

  def assign_sequence_number
    project.with_lock do
      self.sequence_number = project.next_issue_number
      project.increment!(:next_issue_number)
    end
  end
end
