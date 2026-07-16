import { useState, useEffect, useCallback, useRef } from 'react'
import { Link, useParams, useNavigate } from 'react-router-dom'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'
import BoardColumn from '../components/BoardColumn'
import IssueCard from '../components/IssueCard'

const COLUMN_STATUSES = ['backlog', 'todo', 'in_progress', 'done']
const BOARD_STATUSES = ['backlog', 'todo', 'in_progress', 'done', 'cancelled']

export default function ProjectBoard() {
  const { workspaceId, projectId } = useParams()
  const { activeWorkspace } = useWorkspaces()
  const navigate = useNavigate()

  const [project, setProject] = useState(null)
  const [issues, setIssues] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)
  const [dragOverStatus, setDragOverStatus] = useState(null)
  const [draggingId, setDraggingId] = useState(null)
  const [showCancelled, setShowCancelled] = useState(false)
  const [updateError, setUpdateError] = useState(null)

  // Ref to store the pre-drag issue snapshot for rollback
  const issuesSnapshot = useRef(null)

  const isMember = activeWorkspace?.role === 'admin' || activeWorkspace?.role === 'member'

  const fetchAll = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const params = new URLSearchParams({ per_page: '200' })
      const [projectRes, issuesRes] = await Promise.all([
        api(`/api/workspaces/${workspaceId}/projects/${projectId}`),
        api(`/api/workspaces/${workspaceId}/projects/${projectId}/issues?${params}`),
      ])
      setProject(projectRes.project)
      setIssues(issuesRes.issues)
    } catch (err) {
      setError(err.body?.error || 'Failed to load issues')
    } finally {
      setLoading(false)
    }
  }, [workspaceId, projectId])

  useEffect(() => {
    fetchAll()
  }, [fetchAll])

  function groupedIssues() {
    const groups = Object.fromEntries(BOARD_STATUSES.map((s) => [s, []]))
    issues.forEach((issue) => {
      if (groups[issue.status]) {
        groups[issue.status].push(issue)
      } else {
        groups.cancelled.push(issue)
      }
    })
    return groups
  }

  // Optimistic update: move the issue locally, then send PATCH
  async function handleStatusChange(issueId, fromStatus, toStatus) {
    if (fromStatus === toStatus) return
    if (!isMember) return

    // Snapshot for rollback
    issuesSnapshot.current = issues

    // Optimistic update
    setIssues((prev) =>
      prev.map((i) => (i.id === issueId ? { ...i, status: toStatus } : i))
    )
    setUpdateError(null)

    try {
      await api(
        `/api/workspaces/${workspaceId}/projects/${projectId}/issues/${issueId}`,
        {
          method: 'PATCH',
          body: JSON.stringify({ status: toStatus }),
        }
      )
      issuesSnapshot.current = null
    } catch (err) {
      // Rollback on failure
      if (issuesSnapshot.current) {
        setIssues(issuesSnapshot.current)
      }
      issuesSnapshot.current = null
      setUpdateError(`Failed to update ${issueId}. Changes reverted.`)
    }
  }

  function handleDragStart(issueId) {
    setDraggingId(issueId)
  }

  function handleDragEnd() {
    setDraggingId(null)
    setDragOverStatus(null)
  }

  function handleDragOver(status) {
    setDragOverStatus(status)
  }

  function handleDragLeave(status) {
    if (dragOverStatus === status) {
      setDragOverStatus(null)
    }
  }

  async function handleDrop(issueId, fromStatus, toStatus) {
    setDraggingId(null)
    setDragOverStatus(null)
    await handleStatusChange(issueId, fromStatus, toStatus)
  }

  if (loading) {
    return (
      <div className="page-panel">
        <p>Loading board...</p>
      </div>
    )
  }

  if (error) {
    return (
      <div className="page-panel">
        <p className="form-error">{error}</p>
      </div>
    )
  }

  const groups = groupedIssues()

  return (
    <div className="page-panel">
      <header className="panel-header">
        <div>
          <h2 style={{ margin: 0 }}>{project?.name || 'Board'}</h2>
          {project && <span className="project-key">{project.key}</span>}
        </div>
        <div className="panel-header-actions">
          <div className="view-tabs">
            <Link
              to={`/w/${workspaceId}/projects/${projectId}`}
              className="view-tab"
            >
              List
            </Link>
            <span className="view-tab active">Board</span>
          </div>
          {isMember && (
            <Link to={`/w/${workspaceId}/projects/${projectId}/issues/new`} className="btn-primary">New issue</Link>
          )}
        </div>
      </header>

      {updateError && (
        <div className="form-error" role="alert">{updateError}</div>
      )}

      {issues.length === 0 && (
        <div className="empty-state">
          <p>No issues yet.</p>
          {isMember && (
            <Link to={`/w/${workspaceId}/projects/${projectId}/issues/new`}>
              Create the first issue
            </Link>
          )}
        </div>
      )}

      {issues.length > 0 && (
        <>
          <div className="board-layout">
            {COLUMN_STATUSES.map((status) => (
              <BoardColumn
                key={status}
                status={status}
                issues={groups[status]}
                isDragOver={dragOverStatus === status}
                onDragOver={handleDragOver}
                onDragLeave={handleDragLeave}
                onDrop={handleDrop}
              >
                {groups[status].map((issue) => (
                  <IssueCard
                    key={issue.id}
                    issue={issue}
                    isMember={isMember}
                    onStatusChange={handleStatusChange}
                    workspaceId={workspaceId}
                    projectId={projectId}
                    dragging={draggingId === issue.id}
                    onDragStart={handleDragStart}
                    onDragEnd={handleDragEnd}
                  />
                ))}
              </BoardColumn>
            ))}
          </div>

          {/* Cancelled issues section */}
          {groups.cancelled.length > 0 && (
            <div className="cancelled-section">
              <button
                className="cancelled-toggle"
                onClick={() => setShowCancelled(!showCancelled)}
                aria-expanded={showCancelled}
              >
                Cancelled ({groups.cancelled.length})
                <span className="chevron">{showCancelled ? '\u25B2' : '\u25BC'}</span>
              </button>
              {showCancelled && (
                <div className="cancelled-issues">
                  {groups.cancelled.map((issue) => (
                    <IssueCard
                      key={issue.id}
                      issue={issue}
                      isMember={isMember}
                      members={[]}
                      onStatusChange={handleStatusChange}
                      workspaceId={workspaceId}
                      projectId={projectId}
                      onDragStart={handleDragStart}
                      onDragEnd={handleDragEnd}
                    />
                  ))}
                </div>
              )}
            </div>
          )}
        </>
      )}
    </div>
  )
}
