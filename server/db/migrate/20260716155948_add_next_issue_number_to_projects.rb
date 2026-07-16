class AddNextIssueNumberToProjects < ActiveRecord::Migration[8.1]
  def up
    add_column :projects, :next_issue_number, :integer, null: false, default: 1

    Project.reset_column_information
    Project.find_each do |project|
      max_seq = Issue.where(project_id: project.id).maximum(:sequence_number) || 0
      project.update_column(:next_issue_number, max_seq + 1)
    end
  end

  def down
    remove_column :projects, :next_issue_number
  end
end
