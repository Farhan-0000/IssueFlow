class ActivityTracker
  def initialize(issue, actor)
    @issue = issue
    @actor = actor
  end

  def track_creation
    @issue.activity_events.create!(
      actor: @actor,
      event_type: "issue_created",
      metadata: {
        "title" => @issue.title,
        "status" => @issue.status,
        "priority" => @issue.priority
      }
    )
  end

  def track_changes(changes)
    changes.each do |field, (old_val, new_val)|
      next if old_val == new_val
      meta = { "from" => old_val, "to" => new_val }

      if field == "assignee_id"
        meta["from_name"] = old_val ? User.find_by(id: old_val)&.name : nil
        meta["to_name"] = new_val ? User.find_by(id: new_val)&.name : nil
      end

      @issue.activity_events.create!(
        actor: @actor,
        event_type: "#{field}_changed",
        metadata: meta
      )
    end
  end

  def track_label_changes(old_ids, new_ids)
    added = new_ids - old_ids
    removed = old_ids - new_ids
    return if added.empty? && removed.empty?

    added_names = Label.where(id: added).pluck(:name)
    removed_names = Label.where(id: removed).pluck(:name)

    @issue.activity_events.create!(
      actor: @actor,
      event_type: "labels_changed",
      metadata: { "added" => added_names, "removed" => removed_names }
    )
  end

  def track_comment_added(comment)
    @issue.activity_events.create!(
      actor: @actor,
      event_type: "comment_added",
      metadata: { "comment_id" => comment.id }
    )
  end
end
