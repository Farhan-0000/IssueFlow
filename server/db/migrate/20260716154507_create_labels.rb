class CreateLabels < ActiveRecord::Migration[8.1]
  def change
    create_table :labels do |t|
      t.string :name, null: false
      t.string :color, null: false, default: "#000000"
      t.references :workspace, null: false, foreign_key: true

      t.timestamps
    end
    add_index :labels, [ :workspace_id, :name ], unique: true,
      name: "index_labels_on_workspace_and_name"
  end
end
