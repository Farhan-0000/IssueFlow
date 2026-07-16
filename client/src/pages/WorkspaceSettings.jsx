import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'

export default function WorkspaceSettings() {
  const { activeWorkspace, selectWorkspace, refreshWorkspaces } = useWorkspaces()
  const navigate = useNavigate()
  const [name, setName] = useState(activeWorkspace?.name || '')
  const [slug, setSlug] = useState(activeWorkspace?.slug || '')
  const [error, setError] = useState(null)
  const [errors, setErrors] = useState([])
  const [submitting, setSubmitting] = useState(false)
  const [deleting, setDeleting] = useState(false)

  const isAdmin = activeWorkspace?.role === 'admin'

  async function handleUpdate(e) {
    e.preventDefault()
    setError(null)
    setErrors([])
    setSubmitting(true)
    try {
      const data = await api(`/api/workspaces/${activeWorkspace.id}`, {
        method: 'PATCH',
        body: JSON.stringify({ name, slug }),
      })
      selectWorkspace(data.workspace)
      await refreshWorkspaces()
    } catch (err) {
      if (err.body?.errors) {
        setErrors(err.body.errors)
      } else {
        setError('Failed to update workspace')
      }
    } finally {
      setSubmitting(false)
    }
  }

  async function handleDelete() {
    if (!window.confirm('Delete this workspace permanently? This cannot be undone.')) return
    setDeleting(true)
    try {
      await api(`/api/workspaces/${activeWorkspace.id}`, { method: 'DELETE' })
      await refreshWorkspaces()
      selectWorkspace(null)
      navigate('/', { replace: true })
    } catch {
      setError('Failed to delete workspace')
      setDeleting(false)
    }
  }

  if (!isAdmin) {
    return (
      <div className="page-panel">
        <h2>Workspace Settings</h2>
        <p>Only workspace admins can change settings.</p>
      </div>
    )
  }

  return (
    <div className="page-panel">
      <h2>Workspace Settings</h2>

      <form onSubmit={handleUpdate} className="settings-form">
        {error && <p className="form-error">{error}</p>}
        {errors.length > 0 && (
          <div className="form-errors">
            {errors.map((msg, i) => <p key={i} className="form-error">{msg}</p>)}
          </div>
        )}

        <div>
          <label htmlFor="ws-name">Name</label>
          <input id="ws-name" value={name} onChange={(e) => setName(e.target.value)} required />
        </div>

        <div>
          <label htmlFor="ws-slug">Slug</label>
          <input id="ws-slug" value={slug} onChange={(e) => setSlug(e.target.value)} required />
        </div>

        <button type="submit" disabled={submitting} className="btn-primary">
          {submitting ? 'Saving...' : 'Save changes'}
        </button>
      </form>

      <hr className="section-divider" />

      <section className="danger-zone">
        <h3>Danger zone</h3>
        <p>Deleting this workspace removes all its data permanently.</p>
        <button onClick={handleDelete} disabled={deleting} className="btn-danger">
          {deleting ? 'Deleting...' : 'Delete workspace'}
        </button>
      </section>
    </div>
  )
}
