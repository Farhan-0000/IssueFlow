class AddCompositeIndexesForPerformance < ActiveRecord::Migration[8.1]
  def change
    add_index :activity_events, [ :issue_id, :created_at ], name: "index_activity_events_on_issue_and_created_at"
    add_index :comments, [ :issue_id, :created_at ], name: "index_comments_on_issue_and_created_at"
  end
end
