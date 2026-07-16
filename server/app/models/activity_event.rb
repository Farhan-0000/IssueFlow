class ActivityEvent < ApplicationRecord
  belongs_to :actor, class_name: "User"
  belongs_to :issue

  validates :event_type, presence: true
end
