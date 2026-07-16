class CreateIssueLabels < ActiveRecord::Migration[8.1]
  def change
    create_table :issue_labels do |t|
      t.references :issue, null: false, foreign_key: { on_delete: :cascade }
      t.references :label, null: false, foreign_key: { on_delete: :cascade }

      t.timestamps
    end
    add_index :issue_labels, [ :issue_id, :label_id ], unique: true,
      name: "index_issue_labels_on_issue_and_label"
  end
end
