class CreateMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table :memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :workspace, null: false, foreign_key: true
      t.integer :role, null: false, default: 1

      t.timestamps
    end
    add_index :memberships, [ :user_id, :workspace_id ], unique: true,
      name: "index_memberships_on_user_and_workspace"
  end
end
