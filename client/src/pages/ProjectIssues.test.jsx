import { render, screen, waitFor } from '@testing-library/react'
import { MemoryRouter, Route, Routes } from 'react-router-dom'
import { AuthProvider } from '../context/AuthContext'
import { WorkspaceProvider } from '../context/WorkspaceContext'
import ProjectIssues from './ProjectIssues'

afterEach(() => {
  vi.restoreAllMocks()
})

function mockFetchAll(emptyIssues = false) {
  global.fetch = vi.fn((url) => {
    if (url === '/api/auth/me') {
      return Promise.resolve({ ok: true, json: () => Promise.resolve({ user: { id: 1, name: 'A', email: 'a@a.com' } }) })
    }
    if (url === '/api/workspaces') {
      return Promise.resolve({ ok: true, json: () => Promise.resolve({ workspaces: [{ id: 1, name: 'WS', slug: 'ws', role: 'admin' }] }) })
    }
    if (url.includes('/members')) {
      return Promise.resolve({ ok: true, json: () => Promise.resolve({ members: [] }) })
    }
    if (url.includes('/projects') && !url.includes('issues')) {
      return Promise.resolve({ ok: true, json: () => Promise.resolve({ project: { id: 1, name: 'API', key: 'API' } }) })
    }
    if (url.includes('/issues')) {
      const issues = emptyIssues ? [] : [{ id: 1, identifier: 'API-1', title: 'First issue', status: 'todo', priority: 'high', assignee: null, due_date: null, labels: [], reporter: { id: 1, name: 'A' }, created_at: '2026-07-16T00:00:00Z', updated_at: '2026-07-16T00:00:00Z' }]
      return Promise.resolve({ ok: true, json: () => Promise.resolve({ issues: issues, meta: { total: issues.length, page: 1, per_page: 25, pages: 1 } }) })
    }
    return Promise.resolve({ ok: true, json: () => Promise.resolve({}) })
  })
}

it("renders issue list for a project", async () => {
  mockFetchAll(false)
  render(
    <MemoryRouter initialEntries={['/w/1/projects/1']}>
      <AuthProvider>
        <WorkspaceProvider>
          <Routes>
            <Route path="/w/:workspaceId/projects/:projectId" element={<ProjectIssues />} />
          </Routes>
        </WorkspaceProvider>
      </AuthProvider>
    </MemoryRouter>
  )

  expect(await screen.findByText('First issue')).toBeInTheDocument()
})

it("shows empty state when no issues", async () => {
  mockFetchAll(true)
  render(
    <MemoryRouter initialEntries={['/w/1/projects/1']}>
      <AuthProvider>
        <WorkspaceProvider>
          <Routes>
            <Route path="/w/:workspaceId/projects/:projectId" element={<ProjectIssues />} />
          </Routes>
        </WorkspaceProvider>
      </AuthProvider>
    </MemoryRouter>
  )

  expect(await screen.findByText(/No issues yet/)).toBeInTheDocument()
})
