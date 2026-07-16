import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'

export default function ProjectCreate() {
  const { activeWorkspace } = useWorkspaces()
  const navigate = useNavigate()
  const [name, setName] = useState('')
  const [key, setKey] = useState('')
  const [description, setDescription] = useState('')
  const [error, setError] = useState(null)
  const [errors, setErrors] = useState([])
  const [submitting, setSubmitting] = useState(false)

  async function handleSubmit(e) {
    e.preventDefault()
    setError(null)
    setErrors([])
    setSubmitting(true)
    try {
      await api(`/api/workspaces/${activeWorkspace.id}/projects`, {
        method: 'POST',
        body: JSON.stringify({ name, key, description }),
      })
      navigate(`/w/${activeWorkspace.id}/projects`)
    } catch (err) {
      if (err.body?.errors) {
        setErrors(err.body.errors)
      } else {
        setError('Failed to create project')
      }
    } finally {
      setSubmitting(false)
    }
  }

  function autoGenerateKey(val) {
    setName(val)
    if (!key) {
      const words = val.split(/\s+/)
      if (words.length >= 2) {
        setKey(words.map((w) => w[0]?.toUpperCase() || '').join('').slice(0, 4))
      } else if (words.length === 1) {
        setKey(words[0].slice(0, 3).toUpperCase())
      }
    }
  }

  return (
    <div className="page-panel">
      <h2>Create project</h2>

      <form onSubmit={handleSubmit} className="create-form">
        {error && <p className="form-error">{error}</p>}
        {errors.length > 0 && (
          <div className="form-errors">
            {errors.map((msg, i) => <p key={i} className="form-error">{msg}</p>)}
          </div>
        )}

        <div>
          <label htmlFor="proj-name">Name</label>
          <input id="proj-name" value={name} onChange={(e) => autoGenerateKey(e.target.value)} required autoFocus />
        </div>

        <div>
          <label htmlFor="proj-key">Key</label>
          <input id="proj-key" value={key} onChange={(e) => setKey(e.target.value.toUpperCase())} required placeholder="e.g. ENG" />
          <span className="help-text">Uppercase letters and numbers, used in issue identifiers (e.g. ENG-1)</span>
        </div>

        <div>
          <label htmlFor="proj-desc">Description <span className="optional">(optional)</span></label>
          <textarea id="proj-desc" value={description} onChange={(e) => setDescription(e.target.value)} rows={3} />
        </div>

        <div className="form-actions">
          <button type="submit" disabled={submitting} className="btn-primary">
            {submitting ? 'Creating...' : 'Create project'}
          </button>
          <button type="button" onClick={() => navigate(-1)} className="btn-secondary">Cancel</button>
        </div>
      </form>
    </div>
  )
}
