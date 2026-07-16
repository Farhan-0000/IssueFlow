export function activityMessage(activity, members) {
  const { event_type, metadata, actor } = activity
  const actorName = actor?.name || 'Someone'

  switch (event_type) {
    case 'issue_created':
      return `${actorName} created this issue`
    case 'title_changed':
      return `${actorName} changed title from "${metadata.from}" to "${metadata.to}"`
    case 'description_changed':
      return `${actorName} updated the description`
    case 'status_changed': {
      const fmt = (s) => (s || '').replace(/_/g, ' ')
      return `${actorName} changed status from ${fmt(metadata.from)} to ${fmt(metadata.to)}`
    }
    case 'priority_changed':
      return `${actorName} changed priority from ${metadata.from || 'none'} to ${metadata.to || 'none'}`
    case 'assignee_id_changed': {
      const fromName = metadata.from_name || metadata.from || 'Unassigned'
      const toName = metadata.to_name || metadata.to || 'Unassigned'
      return `${actorName} changed assignee from ${fromName} to ${toName}`
    }
    case 'due_date_changed': {
      const from = metadata.from || 'none'
      const to = metadata.to || 'none'
      return `${actorName} changed due date from ${from} to ${to}`
    }
    case 'labels_changed': {
      const parts = []
      if (metadata.added?.length) parts.push(`added ${metadata.added.join(', ')}`)
      if (metadata.removed?.length) parts.push(`removed ${metadata.removed.join(', ')}`)
      return `${actorName} ${parts.join(' and ')}`
    }
    case 'comment_added':
      return `${actorName} added a comment`
    default:
      return `${actorName} performed ${event_type}`
  }
}
