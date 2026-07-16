import { useState, useEffect, useCallback } from 'react'
import { useNavigate, useParams } from 'react-router-dom'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'

export default function ProjectSettings() {
  const { activeWorkspace } = useWorkspaces()
  const { projectId } = useParams()
  const navigate = useNavigate()

  const [project, setProject] = useState(null)
  const [loading, setLoading] = useState(true)
  const [fetchError, setFetchError] = useState(null)
  const [name, setName] = useState('')
  const [key, setKey] = useState('')
  const [description, setDescription] = useState('')
  const [error, setError] = useState(null)
  const [errors, setErrors] = useState([])
  const [submitting, setSubmitting] = useState(false)
  const [deleting, setDeleting] = useState(false)

  const fetchProject = useCallback(async () => {
    setLoading(true)
    setFetchError(null)
    try {
      const data = await api(`/api/workspaces/${activeWorkspace.id}/projects/${projectId}`)
      setProject(data.project)
      setName(data.project.name)
      setKey(data.project.key)
      setDescription(data.project.description || '')
    } catch (err) {
      setFetchError(err.body?.error || 'Failed to load project')
    } finally {
      setLoading(false)
    }
  }, [activeWorkspace?.id, projectId])

  useEffect(() => {
    if (activeWorkspace) fetchProject()
  }, [activeWorkspace, fetchProject])

  const isMember = activeWorkspace?.role === 'admin' || activeWorkspace?.role === 'member'

  async function handleUpdate(e) {
    e.preventDefault()
    setError(null)
    setErrors([])
    setSubmitting(true)
    try {
      const data = await api(`/api/workspaces/${activeWorkspace.id}/projects/${projectId}`, {
        method: 'PATCH',
        body: JSON.stringify({ name, key, description }),
      })
      setProject(data.project)
    } catch (err) {
      if (err.body?.errors) {
        setErrors(err.body.errors)
      } else {
        setError('Failed to update project')
      }
    } finally {
      setSubmitting(false)
    }
  }

  async function handleDelete() {
    if (!window.confirm('Delete this project permanently? All issues will be removed too.')) return
    setDeleting(true)
    try {
      await api(`/api/workspaces/${activeWorkspace.id}/projects/${projectId}`, { method: 'DELETE' })
      navigate(`/w/${activeWorkspace.id}/projects`, { replace: true })
    } catch {
      setError('Failed to delete project')
      setDeleting(false)
    }
  }

  if (loading) return <div className="page-panel"><p>Loading...</p></div>
  if (fetchError) return <div className="page-panel"><p className="form-error">{fetchError}</p></div>

  return (
    <div className="page-panel">
      <h2>Project Settings</h2>
      <p className="breadcrumb">{project?.key} &mdash; {project?.name}</p>

      {!isMember && (
        <p>You do not have permission to change project settings.</p>
      )}

      {isMember && (
        <>
          <form onSubmit={handleUpdate} className="settings-form">
            {error && <p className="form-error">{error}</p>}
            {errors.length > 0 && (
              <div className="form-errors">
                {errors.map((msg, i) => <p key={i} className="form-error">{msg}</p>)}
              </div>
            )}

            <div>
              <label htmlFor="proj-name">Name</label>
              <input id="proj-name" value={name} onChange={(e) => setName(e.target.value)} required />
            </div>

            <div>
              <label htmlFor="proj-key">Key</label>
              <input id="proj-key" value={key} onChange={(e) => setKey(e.target.value.toUpperCase())} required />
            </div>

            <div>
              <label htmlFor="proj-desc">Description</label>
              <textarea id="proj-desc" value={description} onChange={(e) => setDescription(e.target.value)} rows={3} />
            </div>

            <button type="submit" disabled={submitting} className="btn-primary">
              {submitting ? 'Saving...' : 'Save changes'}
            </button>
          </form>

          <hr className="section-divider" />

          <section className="danger-zone">
            <h3>Danger zone</h3>
            <p>Deleting this project removes all its issues permanently.</p>
            <button onClick={handleDelete} disabled={deleting} className="btn-danger">
              {deleting ? 'Deleting...' : 'Delete project'}
            </button>
          </section>
        </>
      )}
    </div>
  )
}
