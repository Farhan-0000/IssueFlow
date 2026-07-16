import { useState, useEffect } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { useAuth } from '../context/AuthContext'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'

export default function Sidebar() {
  const { user, logout } = useAuth()
  const { workspaces, activeWorkspace, selectWorkspace } = useWorkspaces()
  const navigate = useNavigate()
  const [switcherOpen, setSwitcherOpen] = useState(false)
  const [menuOpen, setMenuOpen] = useState(false)
  const [projects, setProjects] = useState([])
  const [projectsLoading, setProjectsLoading] = useState(false)

  useEffect(() => {
    if (!activeWorkspace) return
    const controller = new AbortController()
    setProjectsLoading(true)
    api(`/api/workspaces/${activeWorkspace.id}/projects`, { signal: controller.signal })
      .then((data) => setProjects(data.projects))
      .catch(() => { if (!controller.signal.aborted) setProjects([]) })
      .finally(() => { if (!controller.signal.aborted) setProjectsLoading(false) })
    return () => controller.abort()
  }, [activeWorkspace])

  function handleWorkspaceSwitch(ws) {
    selectWorkspace(ws)
    setSwitcherOpen(false)
    navigate(`/w/${ws.id}/projects`)
  }

  async function handleLogout() {
    await logout()
    navigate('/login')
  }

  return (
    <aside className="sidebar">
      <div className="sidebar-section">
        <Link to="/" className="sidebar-logo">IssueFlow</Link>
      </div>

      <div className="sidebar-section">
        <button className="workspace-switcher" onClick={() => setSwitcherOpen(!switcherOpen)} aria-haspopup="listbox" aria-expanded={switcherOpen}>
          <span className="ws-name">{activeWorkspace?.name || 'Select workspace'}</span>
          <span className="ws-chevron">{switcherOpen ? '\u25B2' : '\u25BC'}</span>
        </button>
        {switcherOpen && (
          <ul className="workspace-list" role="listbox" aria-label="Switch workspace">
            {workspaces.map((ws) => (
              <li key={ws.id} role="option" aria-selected={ws.id === activeWorkspace?.id} className={ws.id === activeWorkspace?.id ? 'active' : ''}>
                <button onClick={() => handleWorkspaceSwitch(ws)}>{ws.name}</button>
              </li>
            ))}
            <li role="option"><Link to="/workspaces/new" onClick={() => setSwitcherOpen(false)}>+ New workspace</Link></li>
          </ul>
        )}
      </div>

      {activeWorkspace && (
        <nav className="sidebar-nav" aria-label="Workspace navigation">
          <div className="sidebar-section">
            <h3 className="nav-heading">Projects</h3>
            {projectsLoading && <span className="nav-link text-muted">Loading...</span>}
            {!projectsLoading && projects.length === 0 && (
              <span className="nav-link text-muted">No projects</span>
            )}
            {projects.map((p) => (
              <Link key={p.id} to={`/w/${activeWorkspace.id}/projects/${p.id}`} className="nav-link nav-project">
                <span className="project-dot">{p.key}</span>
                <span className="project-name">{p.name}</span>
              </Link>
            ))}
            <Link to={`/w/${activeWorkspace.id}/projects/new`} className="nav-link">+ New project</Link>
          </div>

          <div className="sidebar-section">
            <h3 className="nav-heading">Workspace</h3>
            <Link to={`/w/${activeWorkspace.id}/members`} className="nav-link">Members</Link>
            <Link to={`/w/${activeWorkspace.id}/settings`} className="nav-link">Settings</Link>
          </div>
        </nav>
      )}

      <div className="sidebar-section sidebar-footer">
        <button className="user-menu-trigger" onClick={() => setMenuOpen(!menuOpen)} aria-haspopup="true" aria-expanded={menuOpen}>
          <span className="user-avatar">{user?.name?.charAt(0)?.toUpperCase()}</span>
          <span className="user-name">{user?.name}</span>
        </button>
        {menuOpen && (
          <div className="user-menu-dropdown" role="menu">
            <button role="menuitem" onClick={handleLogout}>Sign out</button>
          </div>
        )}
      </div>
    </aside>
  )
}
