import { createContext, useContext, useState, useEffect, useCallback } from 'react'
import { api } from '../hooks/useApi'
import { useAuth } from './AuthContext'

const WorkspaceContext = createContext(null)

export function WorkspaceProvider({ children }) {
  const { user } = useAuth()
  const [workspaces, setWorkspaces] = useState([])
  const [activeWorkspace, setActiveWorkspace] = useState(null)
  const [loading, setLoading] = useState(true)

  const fetchWorkspaces = useCallback(async (signal) => {
    if (!user) {
      setWorkspaces([])
      setActiveWorkspace(null)
      setLoading(false)
      return
    }
    try {
      const data = await api('/api/workspaces', { signal })
      setWorkspaces(data.workspaces)
    } catch {
      if (!signal?.aborted) setWorkspaces([])
    } finally {
      if (!signal?.aborted) setLoading(false)
    }
  }, [user])

  useEffect(() => {
    const controller = new AbortController()
    fetchWorkspaces(controller.signal)
    return () => controller.abort()
  }, [fetchWorkspaces])

  const selectWorkspace = useCallback((workspace) => {
    setActiveWorkspace(workspace)
  }, [])

  const refreshWorkspaces = useCallback(async () => {
    const data = await api('/api/workspaces')
    setWorkspaces(data.workspaces)
    return data.workspaces
  }, [])

  return (
    <WorkspaceContext.Provider value={{ workspaces, activeWorkspace, selectWorkspace, loading, refreshWorkspaces, setActiveWorkspace }}>
      {children}
    </WorkspaceContext.Provider>
  )
}

export function useWorkspaces() {
  const ctx = useContext(WorkspaceContext)
  if (!ctx) throw new Error('useWorkspaces must be used within WorkspaceProvider')
  return ctx
}
