import { useState, useEffect } from 'react'
import { useNavigate, useParams } from 'react-router-dom'
import { api } from '../hooks/useApi'

const STATUSES = ['backlog', 'todo', 'in_progress', 'done', 'cancelled']
const PRIORITIES = ['low', 'medium', 'high', 'urgent']

export default function IssueCreate() {
  const { workspaceId, projectId } = useParams()
  const navigate = useNavigate()

  const [members, setMembers] = useState([])
  const [labels, setLabels] = useState([])
  const [title, setTitle] = useState('')
  const [description, setDescription] = useState('')
  const [status, setStatus] = useState('backlog')
  const [priority, setPriority] = useState('medium')
  const [assigneeId, setAssigneeId] = useState('')
  const [dueDate, setDueDate] = useState('')
  const [selectedLabels, setSelectedLabels] = useState([])
  const [error, setError] = useState(null)
  const [errors, setErrors] = useState([])
  const [submitting, setSubmitting] = useState(false)

  useEffect(() => {
    Promise.all([
      api(`/api/workspaces/${workspaceId}/members`),
      api(`/api/workspaces/${workspaceId}/labels`),
    ]).then(([membersRes, labelsRes]) => {
      setMembers(membersRes.members)
      setLabels(labelsRes.labels)
    }).catch(() => {
      setError('Failed to load form data')
    })
  }, [workspaceId])

  function toggleLabel(labelId) {
    setSelectedLabels((prev) =>
      prev.includes(labelId) ? prev.filter((id) => id !== labelId) : [...prev, labelId]
    )
  }

  async function handleSubmit(e) {
    e.preventDefault()
    setError(null)
    setErrors([])
    setSubmitting(true)

    try {
      const body = { title, status, priority }
      if (description) body.description = description
      if (assigneeId) body.assignee_id = parseInt(assigneeId, 10)
      if (dueDate) body.due_date = dueDate
      if (selectedLabels.length > 0) body.label_ids = selectedLabels

      const data = await api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues`, {
        method: 'POST',
        body: JSON.stringify(body),
      })
      navigate(`/w/${workspaceId}/projects/${projectId}/issues/${data.issue.id}`, { replace: true })
    } catch (err) {
      if (err.body?.errors) {
        setErrors(err.body.errors)
      } else {
        setError('Failed to create issue')
      }
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <div className="page-panel">
      <h2>Create issue</h2>

      <form onSubmit={handleSubmit} className="create-form">
        {error && <p className="form-error">{error}</p>}
        {errors.length > 0 && (
          <div className="form-errors">
            {errors.map((msg, i) => <p key={i} className="form-error">{msg}</p>)}
          </div>
        )}

        <div>
          <label htmlFor="issue-title">Title <span className="required">*</span></label>
          <input id="issue-title" value={title} onChange={(e) => setTitle(e.target.value)} required autoFocus />
        </div>

        <div>
          <label htmlFor="issue-desc">Description</label>
          <textarea id="issue-desc" value={description} onChange={(e) => setDescription(e.target.value)} rows={4} />
        </div>

        <div className="form-row">
          <div>
            <label htmlFor="issue-status">Status</label>
            <select id="issue-status" value={status} onChange={(e) => setStatus(e.target.value)}>
              {STATUSES.map((s) => (
                <option key={s} value={s}>{s.replace(/_/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase())}</option>
              ))}
            </select>
          </div>

          <div>
            <label htmlFor="issue-priority">Priority</label>
            <select id="issue-priority" value={priority} onChange={(e) => setPriority(e.target.value)}>
              {PRIORITIES.map((p) => (
                <option key={p} value={p}>{p.charAt(0).toUpperCase() + p.slice(1)}</option>
              ))}
            </select>
          </div>
        </div>

        <div className="form-row">
          <div>
            <label htmlFor="issue-assignee">Assignee</label>
            <select id="issue-assignee" value={assigneeId} onChange={(e) => setAssigneeId(e.target.value)}>
              <option value="">Unassigned</option>
              {members.map((m) => (
                <option key={m.id} value={m.user_id}>{m.name}</option>
              ))}
            </select>
          </div>

          <div>
            <label htmlFor="issue-due">Due date</label>
            <input id="issue-due" type="date" value={dueDate} onChange={(e) => setDueDate(e.target.value)} />
          </div>
        </div>

        {labels.length > 0 && (
          <div>
            <label>Labels</label>
            <div className="label-picker">
              {labels.map((l) => (
                <button
                  key={l.id}
                  type="button"
                  className={`label-chip ${selectedLabels.includes(l.id) ? 'selected' : ''}`}
                  style={{ '--label-color': l.color }}
                  onClick={() => toggleLabel(l.id)}
                  aria-pressed={selectedLabels.includes(l.id)}
                >
                  {l.name}
                </button>
              ))}
            </div>
          </div>
        )}

        <div className="form-actions">
          <button type="submit" disabled={submitting} className="btn-primary">
            {submitting ? 'Creating...' : 'Create issue'}
          </button>
          <button type="button" onClick={() => navigate(-1)} className="btn-secondary">Cancel</button>
        </div>
      </form>
    </div>
  )
}
