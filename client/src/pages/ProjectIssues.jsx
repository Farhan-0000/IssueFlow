import { useState, useEffect, useCallback } from 'react'
import { Link, useParams, useNavigate } from 'react-router-dom'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'
import { StatusBadge, PriorityBadge } from '../components/IssueBadge'

const STATUSES = ['', 'backlog', 'todo', 'in_progress', 'done', 'cancelled']
const PRIORITIES = ['', 'low', 'medium', 'high', 'urgent']

export default function ProjectIssues() {
  const { workspaceId, projectId } = useParams()
  const { activeWorkspace } = useWorkspaces()
  const navigate = useNavigate()

  const [project, setProject] = useState(null)
  const [issues, setIssues] = useState([])
  const [meta, setMeta] = useState(null)
  const [members, setMembers] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)

  const [status, setStatus] = useState('')
  const [priority, setPriority] = useState('')
  const [assigneeId, setAssigneeId] = useState('')
  const [search, setSearch] = useState('')
  const [page, setPage] = useState(1)
  const [searchInput, setSearchInput] = useState('')

  const isMember = activeWorkspace?.role === 'admin' || activeWorkspace?.role === 'member'

  const fetchIssues = useCallback(async (signal) => {
    setLoading(true)
    setError(null)
    try {
      const params = new URLSearchParams()
      if (status) params.set('status', status)
      if (priority) params.set('priority', priority)
      if (assigneeId) params.set('assignee_id', assigneeId)
      if (search) params.set('search', search)
      params.set('page', page.toString())
      params.set('per_page', '25')

      const [projectRes, issuesRes] = await Promise.all([
        api(`/api/workspaces/${workspaceId}/projects/${projectId}`, { signal }),
        api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues?${params}`, { signal }),
      ])
      if (signal?.aborted) return
      setProject(projectRes.project)
      setIssues(issuesRes.issues)
      setMeta(issuesRes.meta)
    } catch (err) {
      if (signal?.aborted) return
      setError(err.body?.error || 'Failed to load issues')
    } finally {
      if (!signal?.aborted) setLoading(false)
    }
  }, [workspaceId, projectId, status, priority, assigneeId, search, page])

  const fetchMembers = useCallback(async (signal) => {
    try {
      const data = await api(`/api/workspaces/${workspaceId}/members`, { signal })
      if (!signal?.aborted) setMembers(data.members)
    } catch {
      if (!signal?.aborted) {}
    }
  }, [workspaceId])

  useEffect(() => {
    const controller = new AbortController()
    fetchMembers(controller.signal)
    return () => controller.abort()
  }, [fetchMembers])

  useEffect(() => {
    const controller = new AbortController()
    fetchIssues(controller.signal)
    return () => controller.abort()
  }, [fetchIssues])

  function handleSearch(e) {
    e.preventDefault()
    setSearch(searchInput)
    setPage(1)
  }

  function handleFilterReset() {
    setStatus('')
    setPriority('')
    setAssigneeId('')
    setSearch('')
    setSearchInput('')
    setPage(1)
  }

  if (error && !loading) {
    return <div className="page-panel"><p className="form-error">{error}</p></div>
  }

  const hasFilters = status || priority || assigneeId || search

  return (
    <div className="page-panel">
      <header className="panel-header">
        <div>
          <h2 style={{ margin: 0 }}>{project?.name || 'Issues'}</h2>
          {project && <span className="project-key">{project.key}</span>}
        </div>
        <div className="panel-header-actions">
          <div className="view-tabs">
            <span className="view-tab active">List</span>
            <Link
              to={`/w/${workspaceId}/projects/${projectId}/board`}
              className="view-tab"
            >
              Board
            </Link>
          </div>
          {isMember && (
            <Link to={`/w/${workspaceId}/projects/${projectId}/issues/new`} className="btn-primary">New issue</Link>
          )}
        </div>
      </header>

      <div className="filter-bar">
        <form onSubmit={handleSearch} className="search-form">
          <input
            type="search"
            value={searchInput}
            onChange={(e) => setSearchInput(e.target.value)}
            placeholder="Search issues..."
            aria-label="Search issues"
          />
        </form>

        <select value={status} onChange={(e) => { setStatus(e.target.value); setPage(1) }} aria-label="Filter by status">
          <option value="">All statuses</option>
          {STATUSES.filter(Boolean).map((s) => (
            <option key={s} value={s}>{s.replace(/_/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase())}</option>
          ))}
        </select>

        <select value={priority} onChange={(e) => { setPriority(e.target.value); setPage(1) }} aria-label="Filter by priority">
          <option value="">All priorities</option>
          {PRIORITIES.filter(Boolean).map((p) => (
            <option key={p} value={p}>{p.charAt(0).toUpperCase() + p.slice(1)}</option>
          ))}
        </select>

        <select value={assigneeId} onChange={(e) => { setAssigneeId(e.target.value); setPage(1) }} aria-label="Filter by assignee">
          <option value="">All assignees</option>
          {members.map((m) => (
            <option key={m.id} value={m.user_id}>{m.name}</option>
          ))}
        </select>

        {hasFilters && (
          <button onClick={handleFilterReset} className="btn-secondary btn-small">Clear</button>
        )}
      </div>

      {loading && <p>Loading issues...</p>}

      {!loading && issues.length === 0 && (
        <div className="empty-state">
          <p>{hasFilters ? 'No issues match your filters.' : 'No issues yet.'}</p>
          {isMember && !hasFilters && (
            <Link to={`/w/${workspaceId}/projects/${projectId}/issues/new`}>Create the first issue</Link>
          )}
        </div>
      )}

      {!loading && issues.length > 0 && (
        <>
          <table className="issue-table" aria-label="Issues">
            <thead>
              <tr>
                <th>ID</th>
                <th>Title</th>
                <th>Status</th>
                <th>Priority</th>
                <th>Assignee</th>
                <th>Due</th>
              </tr>
            </thead>
            <tbody>
              {issues.map((issue) => (
                <tr key={issue.id}>
                  <td className="issue-id">
                    <Link to={`/w/${workspaceId}/projects/${projectId}/issues/${issue.id}`}>
                      {issue.identifier}
                    </Link>
                  </td>
                  <td className="issue-title-cell">
                    <Link to={`/w/${workspaceId}/projects/${projectId}/issues/${issue.id}`}>
                      {issue.title}
                    </Link>
                  </td>
                  <td><StatusBadge status={issue.status} /></td>
                  <td><PriorityBadge priority={issue.priority} /></td>
                  <td className="issue-assignee">{issue.assignee?.name || '—'}</td>
                  <td className="issue-due">{issue.due_date || '—'}</td>
                </tr>
              ))}
            </tbody>
          </table>

          {meta && meta.pages > 1 && (
            <div className="pagination" role="navigation" aria-label="Pagination">
              <button disabled={page <= 1} onClick={() => setPage(page - 1)} className="btn-secondary btn-small">Previous</button>
              <span className="page-info">Page {meta.page} of {meta.pages}</span>
              <button disabled={page >= meta.pages} onClick={() => setPage(page + 1)} className="btn-secondary btn-small">Next</button>
            </div>
          )}
        </>
      )}
    </div>
  )
}
