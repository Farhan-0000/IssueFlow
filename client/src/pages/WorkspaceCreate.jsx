import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'

export default function WorkspaceCreate() {
  const { selectWorkspace, refreshWorkspaces } = useWorkspaces()
  const navigate = useNavigate()
  const [name, setName] = useState('')
  const [slug, setSlug] = useState('')
  const [error, setError] = useState(null)
  const [errors, setErrors] = useState([])
  const [submitting, setSubmitting] = useState(false)

  async function handleSubmit(e) {
    e.preventDefault()
    setError(null)
    setErrors([])
    setSubmitting(true)
    try {
      const data = await api('/api/workspaces', {
        method: 'POST',
        body: JSON.stringify({ name, slug: slug || undefined }),
      })
      const ws = data.workspace
      await refreshWorkspaces()
      selectWorkspace(ws)
      navigate(`/w/${ws.id}/projects`, { replace: true })
    } catch (err) {
      if (err.body?.errors) {
        setErrors(err.body.errors)
      } else {
        setError('Failed to create workspace')
      }
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <div className="page-center">
      <header className="selection-header">
        <h1>Create workspace</h1>
      </header>

      <form onSubmit={handleSubmit} className="create-form">
        {error && <p className="form-error">{error}</p>}
        {errors.length > 0 && (
          <div className="form-errors">
            {errors.map((msg, i) => <p key={i} className="form-error">{msg}</p>)}
          </div>
        )}

        <div>
          <label htmlFor="ws-name">Name</label>
          <input id="ws-name" value={name} onChange={(e) => setName(e.target.value)} required autoFocus />
        </div>

        <div>
          <label htmlFor="ws-slug">Slug <span className="optional">(optional)</span></label>
          <input id="ws-slug" value={slug} onChange={(e) => setSlug(e.target.value)} placeholder="auto-generated from name" />
        </div>

        <div className="form-actions">
          <button type="submit" disabled={submitting} className="btn-primary">
            {submitting ? 'Creating...' : 'Create workspace'}
          </button>
          <button type="button" onClick={() => navigate(-1)} className="btn-secondary">Cancel</button>
        </div>
      </form>
    </div>
  )
}
