import { useState, useEffect } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { useAuth } from '../context/AuthContext'
import { useWorkspaces } from '../context/WorkspaceContext'

export default function WorkspaceSelection() {
  const { user, logout } = useAuth()
  const { workspaces, loading, selectWorkspace } = useWorkspaces()
  const navigate = useNavigate()
  const [menuOpen, setMenuOpen] = useState(false)

  useEffect(() => {
    if (!loading && workspaces.length === 1) {
      selectWorkspace(workspaces[0])
      navigate(`/w/${workspaces[0].id}/projects`, { replace: true })
    }
  }, [loading, workspaces, selectWorkspace, navigate])

  async function handleLogout() {
    await logout()
    navigate('/login')
  }

  if (loading) return <p>Loading...</p>

  return (
    <div className="page-center">
      <header className="selection-header">
        <h1>IssueFlow</h1>
        <div className="user-info">
          <span>{user?.name}</span>
          <button className="user-menu-trigger" onClick={() => setMenuOpen(!menuOpen)} aria-haspopup="true" aria-expanded={menuOpen}>
            {user?.name?.charAt(0)?.toUpperCase()}
          </button>
          {menuOpen && (
            <div className="user-menu-dropdown right" role="menu">
              <button role="menuitem" onClick={handleLogout}>Sign out</button>
            </div>
          )}
        </div>
      </header>

      <section className="selection-list">
        <h2>Workspaces</h2>
        {workspaces.length === 0 && (
          <div className="empty-state">
            <p>No workspaces yet. Create one to get started.</p>
          </div>
        )}
        <div className="workspace-cards">
          {workspaces.map((ws) => (
            <button key={ws.id} className="workspace-card" onClick={() => { selectWorkspace(ws); navigate(`/w/${ws.id}/projects`) }}>
              <strong>{ws.name}</strong>
              <span className="ws-slug">{ws.slug}</span>
              <span className="ws-role">{ws.role}</span>
            </button>
          ))}
        </div>
        <Link to="/workspaces/new" className="btn-primary">Create workspace</Link>
      </section>
    </div>
  )
}
