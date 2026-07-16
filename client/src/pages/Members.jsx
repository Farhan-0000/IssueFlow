import { useState, useEffect, useCallback } from 'react'
import { useWorkspaces } from '../context/WorkspaceContext'
import { api } from '../hooks/useApi'

export default function Members() {
  const { activeWorkspace } = useWorkspaces()
  const [members, setMembers] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)
  const [addEmail, setAddEmail] = useState('')
  const [addRole, setAddRole] = useState('member')
  const [addError, setAddError] = useState(null)
  const [adding, setAdding] = useState(false)

  const isAdmin = activeWorkspace?.role === 'admin'

  const fetchMembers = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const data = await api(`/api/workspaces/${activeWorkspace.id}/members`)
      setMembers(data.members)
    } catch (err) {
      setError(err.body?.error || 'Failed to load members')
    } finally {
      setLoading(false)
    }
  }, [activeWorkspace?.id])

  useEffect(() => {
    if (activeWorkspace) fetchMembers()
  }, [activeWorkspace, fetchMembers])

  async function handleAdd(e) {
    e.preventDefault()
    setAddError(null)
    setAdding(true)
    try {
      const data = await api(`/api/workspaces/${activeWorkspace.id}/members`, {
        method: 'POST',
        body: JSON.stringify({ email: addEmail, role: addRole }),
      })
      setMembers((prev) => [...prev, data.member])
      setAddEmail('')
    } catch (err) {
      setAddError(err.body?.error || err.body?.errors?.[0] || 'Failed to add member')
    } finally {
      setAdding(false)
    }
  }

  async function handleRoleChange(membershipId, newRole) {
    try {
      const data = await api(`/api/workspaces/${activeWorkspace.id}/members/${membershipId}`, {
        method: 'PATCH',
        body: JSON.stringify({ role: newRole }),
      })
      setMembers((prev) => prev.map((m) => m.id === membershipId ? data.member : m))
    } catch (err) {
      setError(err.body?.error || 'Failed to update role')
    }
  }

  async function handleRemove(membershipId) {
    if (!window.confirm('Remove this member from the workspace?')) return
    try {
      await api(`/api/workspaces/${activeWorkspace.id}/members/${membershipId}`, { method: 'DELETE' })
      setMembers((prev) => prev.filter((m) => m.id !== membershipId))
    } catch (err) {
      setError(err.body?.error || 'Failed to remove member')
    }
  }

  if (loading) return <div className="page-panel"><p>Loading members...</p></div>
  if (error) return <div className="page-panel"><p className="form-error">{error}</p></div>

  return (
    <div className="page-panel">
      <h2>Members</h2>

      {isAdmin && (
        <form onSubmit={handleAdd} className="inline-form">
          <input
            type="email"
            value={addEmail}
            onChange={(e) => setAddEmail(e.target.value)}
            placeholder="Email address"
            required
            aria-label="Member email"
          />
          <select value={addRole} onChange={(e) => setAddRole(e.target.value)} aria-label="Role">
            <option value="member">Member</option>
            <option value="admin">Admin</option>
            <option value="viewer">Viewer</option>
          </select>
          <button type="submit" disabled={adding} className="btn-primary">
            {adding ? 'Adding...' : 'Add member'}
          </button>
        </form>
      )}
      {addError && <p className="form-error">{addError}</p>}

      {members.length === 0 && (
        <div className="empty-state"><p>No members found.</p></div>
      )}

      <table className="member-table" aria-label="Workspace members">
        <thead>
          <tr>
            <th>Name</th>
            <th>Email</th>
            <th>Role</th>
            {isAdmin && <th>Actions</th>}
          </tr>
        </thead>
        <tbody>
          {members.map((m) => (
            <tr key={m.id}>
              <td>{m.name}</td>
              <td>{m.email}</td>
              <td>
                {isAdmin ? (
                  <select value={m.role} onChange={(e) => handleRoleChange(m.id, e.target.value)} aria-label={`Role for ${m.name}`}>
                    <option value="admin">Admin</option>
                    <option value="member">Member</option>
                    <option value="viewer">Viewer</option>
                  </select>
                ) : (
                  m.role
                )}
              </td>
              {isAdmin && (
                <td>
                  <button onClick={() => handleRemove(m.id)} className="btn-small-danger" aria-label={`Remove ${m.name}`}>
                    Remove
                  </button>
                </td>
              )}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
