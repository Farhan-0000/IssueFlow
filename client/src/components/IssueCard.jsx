import { PriorityBadge } from './IssueBadge'
import { Link } from 'react-router-dom'

const STATUSES = ['backlog', 'todo', 'in_progress', 'done', 'cancelled']

const STATUS_LABELS = {
  backlog: 'Backlog',
  todo: 'Todo',
  in_progress: 'In Progress',
  done: 'Done',
  cancelled: 'Cancelled',
}

export default function IssueCard({ issue, isMember, onStatusChange, workspaceId, projectId, dragging, onDragStart, onDragEnd }) {
  function handleDragStart(e) {
    e.dataTransfer.setData('text/plain', JSON.stringify({ issueId: issue.id, fromStatus: issue.status }))
    e.dataTransfer.effectAllowed = 'move'
    onDragStart?.(issue.id)
  }

  function handleDragEnd() {
    onDragEnd?.()
  }

  function handleStatusChange(e) {
    onStatusChange(issue.id, issue.status, e.target.value)
  }

  return (
    <div
      className={`issue-card ${dragging ? 'dragging' : ''}`}
      draggable={isMember}
      onDragStart={isMember ? handleDragStart : undefined}
      onDragEnd={isMember ? handleDragEnd : undefined}
    >
      <div className="card-header">
        <Link
          to={`/w/${workspaceId}/projects/${projectId}/issues/${issue.id}`}
          className="card-identifier"
          onClick={(e) => e.stopPropagation()}
        >
          {issue.identifier}
        </Link>
        <PriorityBadge priority={issue.priority} />
      </div>

      <p className="card-title">{issue.title}</p>

      <div className="card-meta">
        {issue.assignee && (
          <span className="card-assignee" title={issue.assignee.name}>
            {issue.assignee.name.split(' ').map((n) => n[0]).join('').toUpperCase().slice(0, 2)}
          </span>
        )}
        <div className="card-labels">
          {issue.labels?.slice(0, 3).map((l) => (
            <span key={l.id} className="card-label" style={{ '--label-color': l.color }} title={l.name}>
              {l.name}
            </span>
          ))}
          {issue.labels?.length > 3 && (
            <span className="card-label-overflow" title={issue.labels.slice(3).map((l) => l.name).join(', ')}>
              +{issue.labels.length - 3}
            </span>
          )}
        </div>
      </div>

      {isMember && (
        <select
          className="card-status-select"
          value={issue.status}
          onChange={handleStatusChange}
          onClick={(e) => e.stopPropagation()}
          aria-label={`Change status for ${issue.identifier}`}
          title="Change status"
        >
          {STATUSES.map((s) => (
            <option key={s} value={s}>{STATUS_LABELS[s]}</option>
          ))}
        </select>
      )}
    </div>
  )
}
