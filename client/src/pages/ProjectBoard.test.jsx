import { useEffect } from 'react'
import { render, screen, fireEvent, waitFor } from '@testing-library/react'
import { MemoryRouter, Route, Routes } from 'react-router-dom'
import { AuthProvider } from '../context/AuthContext'
import { WorkspaceProvider, useWorkspaces } from '../context/WorkspaceContext'
import ProjectBoard from './ProjectBoard'

afterEach(() => {
  vi.restoreAllMocks()
})

function buildFetch(role = 'admin', issueOverrides = {}) {
  const defaults = {
    id: 1, identifier: 'API-1', title: 'First issue',
    status: 'todo', priority: 'high',
    assignee: null, due_date: null, labels: [],
    reporter: { id: 1, name: 'A' },
    created_at: '2026-07-16T00:00:00Z', updated_at: '2026-07-16T00:00:00Z',
  }
  const mockIssues = [
    { ...defaults, ...issueOverrides, id: 1, title: 'Backlog issue', status: 'backlog' },
    { ...defaults, ...issueOverrides, id: 2, title: 'Todo issue', status: 'todo', assignee: { id: 2, name: 'Bob' } },
    { ...defaults, ...issueOverrides, id: 3, title: 'In progress issue', status: 'in_progress', priority: 'urgent', labels: [{ id: 1, name: 'bug', color: '#e53e3e' }] },
    { ...defaults, ...issueOverrides, id: 4, title: 'Done issue', status: 'done' },
    { ...defaults, ...issueOverrides, id: 5, title: 'Cancelled issue', status: 'cancelled' },
  ]

  global.fetch = vi.fn((url) => {
    if (url === '/api/auth/me') {
      return Promise.resolve({ ok: true, json: () => Promise.resolve({ user: { id: 1, name: 'A', email: 'a@a.com' } }) })
    }
    if (url === '/api/workspaces') {
      return Promise.resolve({ ok: true, json: () => Promise.resolve({ workspaces: [{ id: 1, name: 'WS', slug: 'ws', role }] }) })
    }
    if (url.includes('/projects') && !url.includes('issues')) {
      return Promise.resolve({ ok: true, json: () => Promise.resolve({ project: { id: 1, name: 'API', key: 'API' } }) })
    }
    if (url.includes('/issues')) {
      return Promise.resolve({ ok: true, json: () => Promise.resolve({ issues: mockIssues, meta: { total: 5, page: 1, per_page: 200, pages: 1 } }) })
    }
    return Promise.resolve({ ok: true, json: () => Promise.resolve({}) })
  })
  return mockIssues
}

function WorkspaceSetup({ children }) {
  const { selectWorkspace, workspaces } = useWorkspaces()
  useEffect(() => {
    if (workspaces.length > 0) {
      selectWorkspace(workspaces[0])
    }
  }, [workspaces, selectWorkspace])
  return <>{children}</>
}

function renderBoard(role = 'admin') {
  buildFetch(role)
  return render(
    <MemoryRouter initialEntries={['/w/1/projects/1/board']}>
      <AuthProvider>
        <WorkspaceProvider>
          <WorkspaceSetup>
            <Routes>
              <Route path="/w/:workspaceId/projects/:projectId/board" element={<ProjectBoard />} />
            </Routes>
          </WorkspaceSetup>
        </WorkspaceProvider>
      </AuthProvider>
    </MemoryRouter>
  )
}

describe("ProjectBoard", () => {
  it("renders columns for each status", async () => {
    renderBoard()
    expect(await screen.findByText('Backlog')).toBeInTheDocument()
    expect(screen.getByText('Todo')).toBeInTheDocument()
    expect(screen.getByText('In Progress')).toBeInTheDocument()
    expect(screen.getByText('Done')).toBeInTheDocument()
  })

  it("shows issue cards in correct columns", async () => {
    renderBoard()
    expect(await screen.findByText('Backlog issue')).toBeInTheDocument()
    expect(screen.getByText('Todo issue')).toBeInTheDocument()
    expect(screen.getByText('In progress issue')).toBeInTheDocument()
    expect(screen.getByText('Done issue')).toBeInTheDocument()
  })

  it("shows issue count per column", async () => {
    renderBoard()
    const counts = await screen.findAllByText('1')
    expect(counts.length).toBeGreaterThanOrEqual(4)
  })

  it("shows assignee initials on cards", async () => {
    renderBoard()
    expect(await screen.findByText('B')).toBeInTheDocument()
  })

  it("shows priority badge on cards", async () => {
    renderBoard()
    expect(await screen.findByText('Urgent')).toBeInTheDocument()
  })

  it("shows labels on cards", async () => {
    renderBoard()
    expect(await screen.findByText('bug')).toBeInTheDocument()
  })

  it("shows empty state for columns with no issues", async () => {
    buildFetch('admin')
    const singleIssue = [{ id: 1, identifier: 'API-1', title: 'Only issue', status: 'todo', priority: 'medium', assignee: null, due_date: null, labels: [], reporter: { id: 1, name: 'A' }, created_at: '2026-07-16T00:00:00Z', updated_at: '2026-07-16T00:00:00Z' }]
    global.fetch = vi.fn((url) => {
      if (url === '/api/auth/me') {
        return Promise.resolve({ ok: true, json: () => Promise.resolve({ user: { id: 1, name: 'A', email: 'a@a.com' } }) })
      }
      if (url === '/api/workspaces') {
        return Promise.resolve({ ok: true, json: () => Promise.resolve({ workspaces: [{ id: 1, name: 'WS', slug: 'ws', role: 'admin' }] }) })
      }
      if (url.includes('/projects') && !url.includes('issues')) {
        return Promise.resolve({ ok: true, json: () => Promise.resolve({ project: { id: 1, name: 'API', key: 'API' } }) })
      }
      if (url.includes('/issues')) {
        return Promise.resolve({ ok: true, json: () => Promise.resolve({ issues: singleIssue, meta: { total: 1, page: 1, per_page: 200, pages: 1 } }) })
      }
      return Promise.resolve({ ok: true, json: () => Promise.resolve({}) })
    })
    render(
      <MemoryRouter initialEntries={['/w/1/projects/1/board']}>
        <AuthProvider>
          <WorkspaceProvider>
            <WorkspaceSetup>
              <Routes>
                <Route path="/w/:workspaceId/projects/:projectId/board" element={<ProjectBoard />} />
              </Routes>
            </WorkspaceSetup>
          </WorkspaceProvider>
        </AuthProvider>
      </MemoryRouter>
    )

    const emptyMessages = await screen.findAllByText('No issues')
    expect(emptyMessages.length).toBe(3)
  })

  it("shows cancelled collapsed section", async () => {
    renderBoard()
    expect(await screen.findByText(/Cancelled \(1\)/)).toBeInTheDocument()
  })

  it("expands cancelled section on click", async () => {
    renderBoard()
    const toggle = await screen.findByText(/Cancelled/)
    fireEvent.click(toggle)
    expect(screen.getByText('Cancelled issue')).toBeInTheDocument()
  })

  it("shows status select for members", async () => {
    renderBoard('admin')
    const selects = await screen.findAllByRole('combobox')
    expect(selects.length).toBeGreaterThan(0)
  })

  it("hides status select for viewers", async () => {
    renderBoard('viewer')
    await screen.findByText('Backlog issue')
    expect(screen.queryByRole('combobox')).not.toBeInTheDocument()
  })

  it("changes status via dropdown select", async () => {
    renderBoard()
    await screen.findByText('Todo issue')

    const selects = await screen.findAllByRole('combobox')
    expect(selects.length).toBeGreaterThan(0)

    // Change a status — the optimistic update should update the local state immediately
    fireEvent.change(selects[0], { target: { value: 'in_progress' } })
  })

  it("shows error on failed API call", async () => {
    buildFetch('admin')

    const originalFetch = global.fetch
    let patchCalled = false
    global.fetch = vi.fn((url, opts) => {
      if (opts?.method === 'PATCH') {
        patchCalled = true
        return Promise.reject(new Error('Network error'))
      }
      return originalFetch(url, opts)
    })

    render(
      <MemoryRouter initialEntries={['/w/1/projects/1/board']}>
        <AuthProvider>
          <WorkspaceProvider>
            <WorkspaceSetup>
              <Routes>
                <Route path="/w/:workspaceId/projects/:projectId/board" element={<ProjectBoard />} />
              </Routes>
            </WorkspaceSetup>
          </WorkspaceProvider>
        </AuthProvider>
      </MemoryRouter>
    )

    await screen.findByText('Todo issue')

    const selects = await screen.findAllByRole('combobox')
    fireEvent.change(selects[0], { target: { value: 'done' } })

    expect(patchCalled).toBe(true)

    await waitFor(() => {
      expect(screen.getByRole('alert')).toBeInTheDocument()
    })
  })

  it("shows list view tab link", async () => {
    renderBoard()
    expect(await screen.findByText('List')).toBeInTheDocument()
  })
})
