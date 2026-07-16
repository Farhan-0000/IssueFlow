import { useState, useEffect, useCallback } from 'react'
import { useParams, useNavigate } from 'react-router-dom'
import { useAuth } from '../context/AuthContext'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'
import { StatusBadge, PriorityBadge } from '../components/IssueBadge'
import { activityMessage } from '../components/activityHelpers'

const STATUSES = ['backlog', 'todo', 'in_progress', 'done', 'cancelled']
const PRIORITIES = ['low', 'medium', 'high', 'urgent']

export default function IssueDetail() {
  const { workspaceId, projectId, issueId } = useParams()
  const { activeWorkspace } = useWorkspaces()
  const { user: currentUser } = useAuth()
  const navigate = useNavigate()

  const [issue, setIssue] = useState(null)
  const [project, setProject] = useState(null)
  const [members, setMembers] = useState([])
  const [labels, setLabels] = useState([])
  const [comments, setComments] = useState([])
  const [activities, setActivities] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)
  const [saving, setSaving] = useState(false)
  const [deleting, setDeleting] = useState(false)

  const [editingTitle, setEditingTitle] = useState(false)
  const [editTitle, setEditTitle] = useState('')
  const [editingDesc, setEditingDesc] = useState(false)
  const [editDesc, setEditDesc] = useState('')

  const [newComment, setNewComment] = useState('')
  const [editingCommentId, setEditingCommentId] = useState(null)
  const [editCommentBody, setEditCommentBody] = useState('')
  const [submittingComment, setSubmittingComment] = useState(false)

  const isMember = activeWorkspace?.role === 'admin' || activeWorkspace?.role === 'member'

  const fetchIssue = useCallback(async (signal) => {
    setLoading(true)
    setError(null)
    try {
      const [issueRes, projectRes, membersRes, labelsRes, commentsRes, activitiesRes] = await Promise.all([
        api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues/${issueId}`, { signal }),
        api(`/api/workspaces/${workspaceId}/projects/${projectId}`, { signal }),
        api(`/api/workspaces/${workspaceId}/members`, { signal }),
        api(`/api/workspaces/${workspaceId}/labels`, { signal }),
        api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues/${issueId}/comments`, { signal }),
        api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues/${issueId}/activities`, { signal }),
      ])
      if (signal?.aborted) return
      setIssue(issueRes.issue)
      setProject(projectRes.project)
      setMembers(membersRes.members)
      setLabels(labelsRes.labels)
      setComments(commentsRes.comments)
      setActivities(activitiesRes.activities)
    } catch (err) {
      if (signal?.aborted) return
      setError(err.body?.error || 'Failed to load issue')
    } finally {
      if (!signal?.aborted) setLoading(false)
    }
  }, [workspaceId, projectId, issueId])

  useEffect(() => {
    const controller = new AbortController()
    fetchIssue(controller.signal)
    return () => controller.abort()
  }, [fetchIssue])

  async function updateIssue(updates) {
    if (!isMember) return
    setSaving(true)
    try {
      const data = await api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues/${issueId}`, {
        method: 'PATCH',
        body: JSON.stringify(updates),
      })
      setIssue(data.issue)
    } catch (err) {
      setError(err.body?.error || err.body?.errors?.[0] || 'Failed to update')
    } finally {
      setSaving(false)
    }
  }

  async function handleSaveTitle() {
    if (editTitle.trim() && editTitle !== issue.title) {
      await updateIssue({ title: editTitle })
    }
    setEditingTitle(false)
  }

  async function handleSaveDesc() {
    if (editDesc !== (issue.description || '')) {
      await updateIssue({ description: editDesc || null })
    }
    setEditingDesc(false)
  }

  async function handleDelete() {
    if (!window.confirm('Delete this issue permanently?')) return
    setDeleting(true)
    try {
      await api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues/${issueId}`, { method: 'DELETE' })
      navigate(`/w/${workspaceId}/projects/${projectId}`, { replace: true })
    } catch {
      setError('Failed to delete issue')
      setDeleting(false)
    }
  }

  function toggleLabel(labelId) {
    const currentIds = issue.labels.map((l) => l.id)
    const newIds = currentIds.includes(labelId)
      ? currentIds.filter((id) => id !== labelId)
      : [...currentIds, labelId]
    updateIssue({ label_ids: newIds })
  }

  async function handleAddComment(e) {
    e.preventDefault()
    if (!newComment.trim() || !isMember) return
    setSubmittingComment(true)
    try {
      const data = await api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues/${issueId}/comments`, {
        method: 'POST',
        body: JSON.stringify({ body: newComment }),
      })
      setComments([...comments, data.comment])
      setNewComment('')
    } catch (err) {
      setError(err.body?.errors?.[0] || 'Failed to add comment')
    } finally {
      setSubmittingComment(false)
    }
  }

  function startEditComment(comment) {
    setEditingCommentId(comment.id)
    setEditCommentBody(comment.body)
  }

  async function handleSaveComment(commentId) {
    if (!editCommentBody.trim()) return
    try {
      const data = await api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues/${issueId}/comments/${commentId}`, {
        method: 'PATCH',
        body: JSON.stringify({ body: editCommentBody }),
      })
      setComments(comments.map((c) => (c.id === commentId ? data.comment : c)))
      setEditingCommentId(null)
      setEditCommentBody('')
    } catch (err) {
      setError(err.body?.errors?.[0] || 'Failed to update comment')
    }
  }

  async function handleDeleteComment(commentId) {
    if (!window.confirm('Delete this comment?')) return
    try {
      await api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues/${issueId}/comments/${commentId}`, {
        method: 'DELETE',
      })
      setComments(comments.filter((c) => c.id !== commentId))
    } catch {
      setError('Failed to delete comment')
    }
  }

  if (loading) return <div className="page-panel"><p>Loading...</p></div>
  if (error) return <div className="page-panel"><p className="form-error">{error}</p></div>
  if (!issue) return <div className="page-panel"><p className="form-error">Issue not found</p></div>

  return (
    <div className="page-panel issue-detail">
      <div className="issue-header">
        <span className="issue-identifier">{issue.identifier}</span>
        <div className="issue-header-actions">
          {isMember && (
            <button onClick={handleDelete} disabled={deleting} className="btn-small-danger">
              {deleting ? 'Deleting...' : 'Delete'}
            </button>
          )}
        </div>
      </div>

      <div className="issue-title-block">
        {editingTitle && isMember ? (
          <div className="inline-edit">
            <input
              value={editTitle}
              onChange={(e) => setEditTitle(e.target.value)}
              onKeyDown={(e) => { if (e.key === 'Enter') handleSaveTitle(); if (e.key === 'Escape') setEditingTitle(false) }}
              autoFocus
            />
            <button onClick={handleSaveTitle} className="btn-primary btn-small">Save</button>
            <button onClick={() => setEditingTitle(false)} className="btn-secondary btn-small">Cancel</button>
          </div>
        ) : (
          <h1
            className="issue-title"
            onClick={() => { if (isMember) { setEditTitle(issue.title); setEditingTitle(true) } }}
            tabIndex={isMember ? 0 : undefined}
            role={isMember ? 'button' : undefined}
            aria-label="Edit title"
          >
            {issue.title}
          </h1>
        )}
      </div>

      <div className="issue-meta">
        <div className="meta-section">
          <div className="meta-row">
            <span className="meta-label">Status</span>
            {isMember ? (
              <select value={issue.status} onChange={(e) => updateIssue({ status: e.target.value })}>
                {STATUSES.map((s) => (
                  <option key={s} value={s}>{s.replace(/_/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase())}</option>
                ))}
              </select>
            ) : (
              <StatusBadge status={issue.status} />
            )}
          </div>

          <div className="meta-row">
            <span className="meta-label">Priority</span>
            {isMember ? (
              <select value={issue.priority} onChange={(e) => updateIssue({ priority: e.target.value })}>
                {PRIORITIES.map((p) => (
                  <option key={p} value={p}>{p.charAt(0).toUpperCase() + p.slice(1)}</option>
                ))}
              </select>
            ) : (
              <PriorityBadge priority={issue.priority} />
            )}
          </div>

          <div className="meta-row">
            <span className="meta-label">Assignee</span>
            {isMember ? (
              <select value={issue.assignee?.id || ''} onChange={(e) => updateIssue({ assignee_id: e.target.value ? parseInt(e.target.value, 10) : null })}>
                <option value="">Unassigned</option>
                {members.map((m) => (
                  <option key={m.id} value={m.user_id}>{m.name}</option>
                ))}
              </select>
            ) : (
              <span>{issue.assignee?.name || 'Unassigned'}</span>
            )}
          </div>

          <div className="meta-row">
            <span className="meta-label">Due date</span>
            {isMember ? (
              <input type="date" value={issue.due_date || ''} onChange={(e) => updateIssue({ due_date: e.target.value || null })} />
            ) : (
              <span>{issue.due_date || '—'}</span>
            )}
          </div>
        </div>

        <div className="meta-section">
          <div className="meta-row">
            <span className="meta-label">Reporter</span>
            <span>{issue.reporter?.name}</span>
          </div>
          <div className="meta-row">
            <span className="meta-label">Created</span>
            <span>{new Date(issue.created_at).toLocaleDateString()}</span>
          </div>
          <div className="meta-row">
            <span className="meta-label">Updated</span>
            <span>{new Date(issue.updated_at).toLocaleDateString()}</span>
          </div>
        </div>
      </div>

      <div className="issue-labels-section">
        <h3>Labels</h3>
        <div className="label-picker">
          {labels.map((l) => {
            const active = issue.labels.some((il) => il.id === l.id)
            return (
              <button
                key={l.id}
                type="button"
                className={`label-chip ${active ? 'selected' : ''}`}
                style={{ '--label-color': l.color }}
                onClick={() => isMember && toggleLabel(l.id)}
                disabled={!isMember}
                aria-pressed={active}
              >
                {l.name}
              </button>
            )
          })}
          {labels.length === 0 && <span className="text-muted">No labels in this workspace</span>}
        </div>
      </div>

      <div className="issue-description-section">
        <h3>Description</h3>
        {editingDesc && isMember ? (
          <div className="inline-edit">
            <textarea value={editDesc} onChange={(e) => setEditDesc(e.target.value)} rows={6} autoFocus />
            <div className="form-actions">
              <button onClick={handleSaveDesc} className="btn-primary btn-small">Save</button>
              <button onClick={() => setEditingDesc(false)} className="btn-secondary btn-small">Cancel</button>
            </div>
          </div>
        ) : (
          <div
            className="issue-description"
            onClick={() => { if (isMember) { setEditDesc(issue.description || ''); setEditingDesc(true) } }}
            tabIndex={isMember ? 0 : undefined}
            role={isMember ? 'button' : undefined}
            aria-label="Edit description"
          >
            {issue.description || <span className="text-muted">Add description...</span>}
          </div>
        )}
      </div>

      <hr className="section-divider" />

      <div className="issue-comments-section">
        <h3>Comments ({comments.length})</h3>

        {isMember && (
          <form className="comment-form" onSubmit={handleAddComment}>
            <textarea
              value={newComment}
              onChange={(e) => setNewComment(e.target.value)}
              placeholder="Add a comment..."
              rows={3}
            />
            <div className="form-actions">
              <button type="submit" className="btn-primary" disabled={submittingComment || !newComment.trim()}>
                {submittingComment ? 'Posting...' : 'Comment'}
              </button>
            </div>
          </form>
        )}

        <div className="comments-list">
          {comments.length === 0 && (
            <p className="text-muted">No comments yet.</p>
          )}
          {comments.map((comment) => (
            <div key={comment.id} className="comment">
              <div className="comment-header">
                <strong>{comment.author?.name}</strong>
                <span className="comment-time">{new Date(comment.created_at).toLocaleString()}</span>
              </div>
              {editingCommentId === comment.id ? (
                <div className="inline-edit">
                  <textarea
                    value={editCommentBody}
                    onChange={(e) => setEditCommentBody(e.target.value)}
                    rows={3}
                    autoFocus
                  />
                  <div className="form-actions">
                    <button onClick={() => handleSaveComment(comment.id)} className="btn-primary btn-small">Save</button>
                    <button onClick={() => { setEditingCommentId(null); setEditCommentBody('') }} className="btn-secondary btn-small">Cancel</button>
                  </div>
                </div>
              ) : (
                <p className="comment-body">{comment.body}</p>
              )}
              {editingCommentId !== comment.id && (
                <div className="comment-actions">
                  {comment.author?.id === currentUser?.id && (
                    <>
                      <button onClick={() => startEditComment(comment)} className="btn-small-secondary">Edit</button>
                      <button onClick={() => handleDeleteComment(comment.id)} className="btn-small-danger">Delete</button>
                    </>
                  )}
                </div>
              )}
            </div>
          ))}
        </div>
      </div>

      <hr className="section-divider" />

      <div className="issue-activity-section">
        <h3>Activity</h3>
        <div className="activity-timeline">
          {activities.length === 0 && (
            <p className="text-muted">No activity recorded.</p>
          )}
          {activities.map((activity) => (
            <div key={activity.id} className="activity-event">
              <div className="activity-dot" />
              <div className="activity-content">
                <p className="activity-message">{activityMessage(activity, members)}</p>
                <span className="activity-time">{new Date(activity.created_at).toLocaleString()}</span>
              </div>
            </div>
          ))}
        </div>
      </div>

      {saving && <p className="text-muted">Saving...</p>}
      {error && <p className="form-error">{error}</p>}
    </div>
  )
}
