# IssueFlow

A collaborative project and issue-tracking platform. Think Linear meets Jira — minimal, focused, and built for small engineering teams who want to track work without drowning in configuration.

Live demo: _not yet deployed_

## Features

- **Workspace management** — Create and manage isolated workspaces, each with its own projects, labels, and members
- **Role-based access** — Three tiers (admin, member, viewer) controlling who can create, edit, or only view work
- **Project and issue tracking** — Create projects with unique keys (e.g., `ENG`, `DSN`), then add issues with auto-generated identifiers like `ENG-42`
- **Kanban board** — Drag issues between Backlog, Todo, In Progress, Done columns. Includes an accessible `<select>` fallback for keyboard and screen-reader users
- **Filtering and search** — Filter issues by status, priority, assignee, or labels; full-text search across titles and descriptions
- **Activity audit trail** — Every status change, assignment, label edit, and comment is recorded and displayed on the issue timeline
- **Comments** — Threaded discussion on individual issues
- **Label system** — Workspace-scoped labels with color coding, attachable to any issue

## Tech Stack

| Layer       | Technology |
|-------------|-----------|
| Frontend    | React 19, React Router 7, Vite 8, JavaScript |
| Backend     | Ruby on Rails 8.1 (API mode), Ruby 3.3 |
| Database    | PostgreSQL 16 |
| Auth        | Cookie-based sessions, bcrypt password hashing |
| Testing     | RSpec 7 (backend), Vitest + React Testing Library (frontend) |
| CI          | GitHub Actions (Brakeman, bundler-audit, RuboCop) |
| Production  | Docker multi-stage, Solid Queue, Solid Cache |

Dependencies are minimal. The frontend has zero UI library dependencies — no Tailwind, no component library. The backend follows vanilla Rails conventions with no heavy framework additions.

## Architecture

```
React Client (Vite dev server :5173)
    │  REST API (JSON over HTTP)
    ▼
Rails Application (API mode, cookie sessions)
    │  ActiveRecord
    ▼
PostgreSQL (8 application tables + Solid Queue + Solid Cache)
```

### Domain Model

```
User ──╼ Membership ──╼ Workspace
 │                        │
 │                        ├── Project ──╼ Issue ──╼ Comment
 │                        │               │          │
 │                        │               ├── ActivityEvent
 │                        │               │
 │                        └── Label ──╼ IssueLabel ──╼ Issue
```

**Key relationships:**
- A **User** belongs to many **Workspaces** through **Memberships** (which carry a role)
- A **Workspace** is the top-level isolation boundary — projects, labels, and members are scoped to it
- A **Project** has a unique key within the workspace and auto-incrementing `sequence_number` for identifiers
- An **Issue** has a human-readable identifier (`PROJECT_KEY-42`), status (backlog/todo/in_progress/done/cancelled), priority, optional assignee, labels, comments, and an activity timeline
- **ActivityEvents** record every meaningful mutation with structured JSON metadata for the timeline UI

### Route Design

Nested RESTful routes mirror the domain hierarchy:

```
/api/workspaces/:workspace_id/projects/:project_id/issues/:issue_id/comments
```

This keeps authorization scoping natural — every nested resource controller first loads its parent workspace and verifies membership before proceeding.

## Engineering Highlights

### Role-Based Authorization

A `WorkspaceAuthorization` concern defines a permission matrix:

```ruby
PERMISSIONS = {
  admin:  %i[manage_workspace manage_members manage_projects manage_issues comment],
  member: %i[view_workspace manage_projects manage_issues comment],
  viewer: %i[view_workspace]
}.freeze
```

Every mutating endpoint calls `authorize_workspace_action` before proceeding. Comment ownership is enforced separately — users can only edit or delete their own comments.

### Workspace Data Isolation

All queries filter through the current workspace. A non-member accessing any workspace-scoped endpoint receives a 403. Cross-workspace access is tested explicitly in the request specs.

### Stable Human-Readable Issue Identifiers

Each project maintains a `next_issue_number` counter. On creation, the issue grabs the next number using `project.with_lock` (row-level lock) and increments the counter atomically. This guarantees:

- Sequential identifiers per project (`ENG-1`, `ENG-2`, ...)
- No gaps or duplicates even under concurrent creation
- Independent sequences per project (`ENG-1` and `DSN-1` can coexist)
- Deleted IDs are never reused

### Filtering and Search

A query object (`IssueQuery`) composes scopes dynamically:

- Filter by status, priority, assignee, or label (single or multiple)
- Full-text search with case-insensitive `ILIKE` on title and description
- Sorting by priority, with pagination via `per_page` and `page`

### Pagination

Server-driven pagination using `page` and `per_page` parameters. Responses include a `meta` block with total count, current page, and total pages. The frontend renders Previous/Next controls.

### Activity Audit Logging

An `ActivityTracker` service records events after every meaningful mutation:

- `issue_created` with title, status, priority
- `status_changed`, `priority_changed`, `assignee_changed`, `title_changed`, etc.
- `labels_changed` with added/removed names
- `comment_added` with comment ID

All events carry structured JSON metadata and are timestamped for chronological display.

### Transactional Integrity

Issue creation and updates wrap the save + label sync + activity tracking in a database transaction. If any step fails, the entire operation rolls back. The sequence number allocation uses `with_lock` to prevent race conditions.

### Optimistic UI Updates

The Kanban board uses an optimistic update pattern with snapshot rollback. When a user drags a card to a new column:

1. The local `issues` array is immmediately updated (optimistic)
2. A ref stores the pre-mutation snapshot
3. A PATCH request updates the server
4. On failure, the snapshot is restored and an error message is displayed

This eliminates perceived latency while preserving data integrity.

### Testing

- **208 backend specs** covering models (validations, associations, enums) and request specs (authentication, authorization, workspace isolation, CRUD, filtering, activity tracking, pagination)
- **21 frontend tests** for routing, auth flows, issue list, and the Kanban board (column rendering, card content, empty states, cancelled section, role-based UI, status changes via dropdown, optimistic update error handling)
- RuboCop enforces Rails/Omakase style with zero offenses

## Screenshots

<!-- 
  TODO: Add screenshots here before publishing.
  
  Suggested screenshots:
  1. Issue list view with filters
  2. Kanban board with cards in columns
  3. Issue detail page with comments and activity timeline
  4. Workspace selection / member management
-->

*Screenshots coming soon.*

## Local Development

### Prerequisites

- Node.js 18+ and npm
- Ruby 3.3+ and Rails 8+
- PostgreSQL 16+

### PostgreSQL

This project uses a dedicated PostgreSQL cluster to avoid OS-level permission issues:

```bash
# One-time: initialize the data directory
initdb -D /path/to/pgdata --auth=trust --username=postgres --encoding=UTF8 --locale=C

# Start PostgreSQL (run this whenever you develop)
postgres -D /path/to/pgdata -p 5433
```

The default port is 5433 to avoid conflicting with a system PostgreSQL on 5432. Configurable via `DB_PORT`.

### Backend Setup

```bash
cd server
cp .env.example .env        # Edit if needed
bundle install
rails db:create
rails db:migrate
rails db:seed               # Optional: loads sample data
```

### Frontend Setup

```bash
cd client
npm install
```

### Running

Terminal 1 (PostgreSQL):
```bash
postgres -D /path/to/pgdata -p 5433
```

Terminal 2 (Rails API):
```bash
cd server
rails server -p 3000
```

Terminal 3 (React dev server):
```bash
cd client
npm run dev
```

Open `http://localhost:5173` in your browser.

### Seed Accounts

After running `rails db:seed`, you can log in as:

| Email               | Password      | Role    |
|---------------------|---------------|---------|
| alice@example.com   | password123   | Admin   |
| bob@example.com     | password123   | Member  |
| carol@example.com   | password123   | Member  |
| dave@example.com    | password123   | Viewer  |

## Environment Variables

See `server/.env.example`:

| Variable        | Default      | Description |
|----------------|--------------|-------------|
| `DB_HOST`      | `127.0.0.1`  | PostgreSQL host |
| `DB_PORT`      | `5433`       | PostgreSQL port |
| `DB_USERNAME`  | `postgres`   | PostgreSQL user |
| `DB_PASSWORD`  | _(empty)_    | PostgreSQL password |
| `FRONTEND_URL` | `http://localhost:5173` | Allowed CORS origin |
| `PORT`         | `3000`       | Rails server port |
| `RAILS_MAX_THREADS` | `5`     | Puma thread pool |

## Database Setup

```bash
cd server
rails db:create          # Creates development and test databases
rails db:migrate         # Runs all pending migrations
rails db:migrate RAILS_ENV=test  # Runs migrations for the test DB
rails db:seed            # Loads sample data (development only)
```

The database contains 8 application tables:

- `users` — name, email, password_digest
- `workspaces` — name, slug (unique)
- `memberships` — user, workspace, role enum
- `projects` — name, key, description, workspace
- `issues` — title, description, status, priority, sequence_number, reporter, assignee, project
- `comments` — body, issue, author
- `labels` — name, color, workspace
- `issue_labels` — join table (issue, label)
- `activity_events` — actor, issue, event_type, jsonb metadata

## Testing

### Backend (RSpec)

```bash
cd server
bundle exec rspec                    # Full suite
bundle exec rspec spec/models        # Model tests only
bundle exec rspec spec/requests      # Request/API tests only
```

### Frontend (Vitest)

```bash
cd client
npx vitest run                       # Single run
npx vitest                           # Watch mode
```

### Linting

```bash
cd server
bundle exec rubocop                  # Ruby style checks

cd client
npm run lint                         # JavaScript linting (oxlint)
```

## API Overview

All endpoints return JSON. Authentication is via session cookie.

### Authentication

| Method | Path | Description |
|--------|------|-------------|
| POST | `/api/auth/register` | Create account |
| POST | `/api/auth/login` | Sign in |
| DELETE | `/api/auth/logout` | Sign out |
| GET | `/api/auth/me` | Current user |

### Workspaces

| Method | Path | Description |
|--------|------|-------------|
| GET/POST | `/api/workspaces` | List / Create |
| GET/PATCH/DELETE | `/api/workspaces/:id` | Show / Update / Destroy |

### Projects

| Method | Path | Description |
|--------|------|-------------|
| GET/POST | `/api/workspaces/:wid/projects` | List / Create |
| GET/PATCH/DELETE | `/api/workspaces/:wid/projects/:pid` | Show / Update / Destroy |

### Issues

| Method | Path | Description |
|--------|------|-------------|
| GET/POST | `/api/workspaces/:wid/projects/:pid/issues` | List / Create |
| GET/PATCH/DELETE | `/api/workspaces/:wid/projects/:pid/issues/:iid` | Show / Update / Destroy |

Query parameters for `GET .../issues`: `status`, `priority`, `assignee_id`, `label_id` (multiple), `search`, `page`, `per_page`, `sort`

### Comments, Labels, Members, Activities

Nested under their parent resources. See `config/routes.rb` for the full route tree.

## Design Decisions

### 1. Cookie-Based Sessions vs. Token Auth

IssueFlow uses server-side cookie sessions rather than JWT or bearer tokens. This avoids the complexity of token storage, refresh cycles, and client-side secret management. The tradeoff is that the API must be served from the same domain as the frontend (or use a proxy in development). For a small-team tool deployed as a monolith, this is simpler and equally secure. If the API needed to serve third-party clients, token-based auth would be required.

### 2. API-Only Rails with Manual Session Middleware

Rails API mode strips out cookies, views, and session middleware by default. IssueFlow re-adds only what it needs (cookies + session store) without pulling in the full middleware stack. This keeps the request pipeline lean while enabling cookie-based auth. The tradeoff is that CSRF protection is not automatically included — acceptable for an SPA using `SameSite=Lax` cookies.

### 3. Native Drag-and-Drop vs. Library

The Kanban board uses the native HTML5 Drag and Drop API instead of a library like `@dnd-kit` or `react-beautiful-dnd`. This eliminates a dependency and keeps the bundle small (283 KB gzipped for the entire app). The tradeoff is that native DnD has limited mobile support and no built-in keyboard accessibility. These gaps are mitigated by the `<select>` dropdown fallback that allows any user to change issue status without dragging.

### 4. Transaction-Safe Sequential Identifiers

Issue identifiers (e.g., `ENG-42`) are generated using `project.with_lock` inside a transaction, which acquires a row-level lock on the project row. This guarantees no gaps and no duplicates even under concurrent creation. The tradeoff is reduced throughput on issue creation — roughly one identifier per transaction per project. For a team creating dozens rather than thousands of issues per hour, this is an acceptable constraint.

### 5. JSONB for Activity Metadata

Activity event metadata is stored as a JSONB column rather than separate tables for each event type or a key-value store. This provides schema flexibility for different event types while keeping the query interface simple (PostgreSQL can index and query JSONB). The tradeoff is weaker type enforcement at the database level — event metadata structure is validated only in application code.

## Future Improvements

- **Real-time collaboration** — Add Action Cable WebSockets so the board and issue list update when another team member makes changes
- **Notifications** — In-app and email notifications for issue assignments, mentions, and status changes
- **Richer search** — Replace `ILIKE` with full-text search (PostgreSQL `tsvector`) for ranked results and fuzzy matching
- **Issue attachments** — File uploads attached to issues and comments using Active Storage
- **Issue templates** — Configurable templates for common issue types (bug, feature, task) with preset fields
- **Time tracking** — Optional time estimates and logged time on issues
- **Webhook API** — Outbound webhooks for integrations with Slack, Discord, or CI systems
- **Mobile-responsive sidebar** — Collapsible navigation for smaller viewports
- **Dark mode** — Theme toggle beyond the existing `prefers-color-scheme` media query

## License

MIT
#   I s s u e F l o w  
 