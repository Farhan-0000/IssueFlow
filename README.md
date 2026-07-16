# IssueFlow

IssueFlow is a collaborative project and issue-tracking platform built for small engineering teams. Think Linear meets Jira: minimal, focused, and designed to help teams track work without drowning in configuration.

> **Live demo:** Not yet deployed

## Features

* **Workspace management** — Create and manage isolated workspaces, each with its own projects, labels, and members.
* **Role-based access control** — Three roles (`admin`, `member`, and `viewer`) determine who can manage, edit, or only view workspace content.
* **Project and issue tracking** — Create projects with unique keys such as `ENG` or `DSN`, then track issues using automatically generated identifiers like `ENG-42`.
* **Kanban board** — Move issues between **Backlog**, **Todo**, **In Progress**, and **Done**. An accessible `<select>` fallback is included for keyboard and screen-reader users.
* **Filtering and search** — Filter issues by status, priority, assignee, or label, and search across issue titles and descriptions.
* **Activity audit trail** — Status changes, assignments, label updates, and comments are recorded and displayed on each issue's timeline.
* **Comments** — Discuss work directly within individual issues.
* **Label system** — Create color-coded, workspace-scoped labels and attach them to issues for organization and filtering.

## Tech Stack

| Layer              | Technology                                                   |
| ------------------ | ------------------------------------------------------------ |
| **Frontend**       | React 19, React Router 7, Vite 8, JavaScript                 |
| **Backend**        | Ruby on Rails 8.1 (API mode), Ruby 3.3                       |
| **Database**       | PostgreSQL 16                                                |
| **Authentication** | Cookie-based sessions, bcrypt password hashing               |
| **Testing**        | RSpec 7 (backend), Vitest + React Testing Library (frontend) |
| **CI**             | GitHub Actions, Brakeman, bundler-audit, RuboCop             |
| **Production**     | Docker multi-stage builds, Solid Queue, Solid Cache          |

Dependencies are intentionally kept minimal. The frontend has no UI framework or component-library dependencies—no Tailwind CSS and no third-party component library. The backend follows standard Rails conventions without heavy framework additions.

## Architecture

```text
┌─────────────────────────────────────────┐
│          React Client                   │
│       Vite dev server :5173             │
└───────────────────┬─────────────────────┘
                    │
                    │ REST API
                    │ JSON over HTTP
                    ▼
┌─────────────────────────────────────────┐
│          Rails Application              │
│     API mode + cookie sessions          │
└───────────────────┬─────────────────────┘
                    │
                    │ Active Record
                    ▼
┌─────────────────────────────────────────┐
│             PostgreSQL                  │
│                                         │
│  Application tables                    │
│  Solid Queue                           │
│  Solid Cache                           │
└─────────────────────────────────────────┘
```

The frontend and backend are separate applications communicating through a REST API. Authentication is handled using cookie-based sessions, while Rails manages persistence through Active Record and PostgreSQL.

## Project Structure

```text
IssueFlow/
├── frontend/        # React + Vite application
└── backend/         # Ruby on Rails API
```

## Development

### Prerequisites

Make sure the following are installed:

* Node.js
* Ruby 3.3
* PostgreSQL 16

### Backend

```bash
cd backend

bundle install
bin/rails db:create db:migrate db:seed
bin/rails server
```

The Rails API will run on the configured development port.

### Frontend

In a separate terminal:

```bash
cd frontend

npm install
npm run dev
```

The frontend development server runs at `http://localhost:5173` by default.

## Testing

### Backend

```bash
cd backend
bundle exec rspec
```

### Frontend

```bash
cd frontend
npm test
```

## Security and Code Quality

The CI pipeline uses GitHub Actions to run automated security and code-quality checks, including:

* **Brakeman** for Rails security analysis
* **bundler-audit** for vulnerable Ruby dependencies
* **RuboCop** for Ruby code quality and style

## Production

IssueFlow is designed for containerized deployment using a multi-stage Docker build. Production infrastructure includes:

* PostgreSQL for application data
* Solid Queue for background jobs
* Solid Cache for caching



