class CreateIssues < ActiveRecord::Migration[8.1]
  def change
    create_table :issues do |t|
      t.string :title, null: false
      t.text :description
      t.integer :status, null: false, default: 0
      t.integer :priority, null: false, default: 1
      t.references :reporter, null: false, foreign_key: { to_table: :users }
      t.references :assignee, null: true, foreign_key: { to_table: :users }
      t.date :due_date
      t.references :project, null: false, foreign_key: true
      t.integer :sequence_number, null: false

      t.timestamps
    end
    add_index :issues, [ :project_id, :sequence_number ], unique: true,
      name: "index_issues_on_project_and_sequence_number"
  end
end
