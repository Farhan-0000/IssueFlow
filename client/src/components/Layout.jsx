import { Outlet, Navigate } from 'react-router-dom'
import { useWorkspaces } from '../context/WorkspaceContext'
import Sidebar from './Sidebar'

export default function Layout() {
  const { activeWorkspace, loading } = useWorkspaces()

  if (loading) return <p>Loading...</p>
  if (!activeWorkspace) return <Navigate to="/" replace />

  return (
    <div className="app-layout">
      <Sidebar />
      <main className="main-content">
        <Outlet />
      </main>
    </div>
  )
}
