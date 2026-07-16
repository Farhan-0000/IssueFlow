class CreateActivityEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :activity_events do |t|
      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.references :issue, null: false, foreign_key: true
      t.string :event_type, null: false
      t.jsonb :metadata, null: false, default: {}

      t.timestamps
    end
    add_index :activity_events, :created_at
  end
end
