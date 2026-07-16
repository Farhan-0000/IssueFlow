import { render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import { AuthProvider } from './context/AuthContext'
import { WorkspaceProvider } from './context/WorkspaceContext'
import App from './App'

afterEach(() => {
  vi.restoreAllMocks()
})

function mockSessionCheck(authenticated = false) {
  if (authenticated) {
    global.fetch = vi.fn((url) => {
      if (url === '/api/auth/me') {
        return Promise.resolve({
          ok: true,
          json: () => Promise.resolve({ user: { id: 1, name: "Alice", email: "alice@example.com" } }),
        })
      }
      if (url === '/api/workspaces') {
        return Promise.resolve({
          ok: true,
          json: () => Promise.resolve({ workspaces: [] }),
        })
      }
      return Promise.resolve({ ok: true, json: () => Promise.resolve({}) })
    })
  } else {
    global.fetch = vi.fn().mockResolvedValueOnce({ ok: false })
  }
}

function renderApp(initialEntries = ['/']) {
  return render(
    <MemoryRouter initialEntries={initialEntries}>
      <AuthProvider>
        <WorkspaceProvider>
          <App />
        </WorkspaceProvider>
      </AuthProvider>
    </MemoryRouter>
  )
}

it("shows loading state initially", () => {
  global.fetch = vi.fn().mockReturnValueOnce(new Promise(() => {}))
  renderApp()
  expect(screen.getByText("Loading...")).toBeInTheDocument()
})

it("redirects to login when not authenticated", async () => {
  mockSessionCheck(false)
  renderApp()
  const heading = await screen.findByText("Sign in to IssueFlow")
  expect(heading).toBeInTheDocument()
})

it("shows workspace selection when authenticated", async () => {
  mockSessionCheck(true)
  renderApp()
  const heading = await screen.findByText("Workspaces")
  expect(heading).toBeInTheDocument()
})

it("renders login page at /login", async () => {
  mockSessionCheck(false)
  renderApp(['/login'])
  const heading = await screen.findByText("Sign in to IssueFlow")
  expect(heading).toBeInTheDocument()
})

it("renders register page at /register", async () => {
  mockSessionCheck(false)
  renderApp(['/register'])
  const heading = await screen.findByText("Create your account")
  expect(heading).toBeInTheDocument()
})
