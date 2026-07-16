class CreateProjects < ActiveRecord::Migration[8.1]
  def change
    create_table :projects do |t|
      t.string :name, null: false
      t.string :key, null: false
      t.text :description
      t.references :workspace, null: false, foreign_key: true

      t.timestamps
    end
    add_index :projects, [ :workspace_id, :key ], unique: true,
      name: "index_projects_on_workspace_and_key"
  end
end
