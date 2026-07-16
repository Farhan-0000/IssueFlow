import { Routes, Route } from 'react-router-dom'
import './App.css'
import { useAuth } from './context/AuthContext'
import ProtectedRoute from './components/ProtectedRoute'
import Layout from './components/Layout'
import Login from './pages/Login'
import Register from './pages/Register'
import WorkspaceSelection from './pages/WorkspaceSelection'
import WorkspaceCreate from './pages/WorkspaceCreate'
import WorkspaceSettings from './pages/WorkspaceSettings'
import Members from './pages/Members'
import ProjectList from './pages/ProjectList'
import ProjectCreate from './pages/ProjectCreate'
import ProjectSettings from './pages/ProjectSettings'
import ProjectIssues from './pages/ProjectIssues'
import ProjectBoard from './pages/ProjectBoard'
import IssueCreate from './pages/IssueCreate'
import IssueDetail from './pages/IssueDetail'

function App() {
  const { loading } = useAuth()

  if (loading) return <p>Loading...</p>

  return (
    <Routes>
      <Route path="/login" element={<Login />} />
      <Route path="/register" element={<Register />} />
      <Route path="/" element={<ProtectedRoute><WorkspaceSelection /></ProtectedRoute>} />
      <Route path="/workspaces/new" element={<ProtectedRoute><WorkspaceCreate /></ProtectedRoute>} />
      <Route path="/w/:workspaceId" element={<ProtectedRoute><Layout /></ProtectedRoute>}>
        <Route index element={<ProjectList />} />
        <Route path="projects" element={<ProjectList />} />
        <Route path="projects/new" element={<ProjectCreate />} />
        <Route path="projects/:projectId" element={<ProjectIssues />} />
        <Route path="projects/:projectId/board" element={<ProjectBoard />} />
        <Route path="projects/:projectId/issues/new" element={<IssueCreate />} />
        <Route path="projects/:projectId/issues/:issueId" element={<IssueDetail />} />
        <Route path="projects/:projectId/settings" element={<ProjectSettings />} />
        <Route path="members" element={<Members />} />
        <Route path="settings" element={<WorkspaceSettings />} />
      </Route>
    </Routes>
  )
}

export default App
