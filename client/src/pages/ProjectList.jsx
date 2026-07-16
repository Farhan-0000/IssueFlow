import { useState, useEffect, useCallback } from 'react'
import { Link } from 'react-router-dom'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'

export default function ProjectList() {
  const { activeWorkspace } = useWorkspaces()
  const [projects, setProjects] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)

  const fetchProjects = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const data = await api(`/api/workspaces/${activeWorkspace.id}/projects`)
      setProjects(data.projects)
    } catch (err) {
      setError(err.body?.error || 'Failed to load projects')
    } finally {
      setLoading(false)
    }
  }, [activeWorkspace?.id])

  useEffect(() => {
    if (activeWorkspace) fetchProjects()
  }, [activeWorkspace, fetchProjects])

  if (loading) return <div className="page-panel"><p>Loading projects...</p></div>
  if (error) return <div className="page-panel"><p className="form-error">{error}</p></div>

  const isMember = activeWorkspace?.role === 'admin' || activeWorkspace?.role === 'member'

  return (
    <div className="page-panel">
      <header className="panel-header">
        <h2>Projects</h2>
        {isMember && (
          <Link to={`/w/${activeWorkspace.id}/projects/new`} className="btn-primary">New project</Link>
        )}
      </header>

      {projects.length === 0 && (
        <div className="empty-state">
          <p>No projects yet.</p>
          {isMember && <Link to={`/w/${activeWorkspace.id}/projects/new`}>Create the first project</Link>}
        </div>
      )}

      <div className="project-list">
        {projects.map((p) => (
          <div key={p.id} className="project-card">
            <div className="project-card-body">
              <h3><Link to={`/w/${activeWorkspace.id}/projects/${p.id}`}>{p.name}</Link></h3>
              <span className="project-key">{p.key}</span>
              {p.description && <p className="project-desc">{p.description}</p>}
            </div>
            <div className="project-card-meta">
              <span>{p.issue_count} issues</span>
              {isMember && (
                <Link to={`/w/${activeWorkspace.id}/projects/${p.id}/settings`} className="nav-link">Settings</Link>
              )}
            </div>
          </div>
        ))}
      </div>
    </div>
  )
}
