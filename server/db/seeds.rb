return if Rails.env.test?

puts "Seeding development database..."

# ── Users ────────────────────────────────────────────────────────────────────

alice = User.create!(
  name: "Alice Johnson",
  email: "alice@example.com",
  password: "password123"
)

bob = User.create!(
  name: "Bob Smith",
  email: "bob@example.com",
  password: "password123"
)

carol = User.create!(
  name: "Carol Williams",
  email: "carol@example.com",
  password: "password123"
)

dave = User.create!(
  name: "Dave Brown",
  email: "dave@example.com",
  password: "password123"
)

puts "  Created #{User.count} users"

# ── Workspace ────────────────────────────────────────────────────────────────

workspace = Workspace.create!(
  name: "Acme Corp",
  slug: "acme-corp"
)

puts "  Created workspace: #{workspace.name}"

# ── Memberships ──────────────────────────────────────────────────────────────

memberships_data = [
  { user: alice, workspace: workspace, role: :admin },
  { user: bob, workspace: workspace, role: :member },
  { user: carol, workspace: workspace, role: :member },
  { user: dave, workspace: workspace, role: :viewer }
]

memberships_data.each do |data|
  Membership.create!(**data)
end

puts "  Created #{memberships_data.size} memberships"

# ── Labels ───────────────────────────────────────────────────────────────────

labels_data = [
  { name: "bug", color: "#e53e3e", workspace: workspace },
  { name: "feature", color: "#38a169", workspace: workspace },
  { name: "enhancement", color: "#3182ce", workspace: workspace },
  { name: "documentation", color: "#d69e2e", workspace: workspace },
  { name: "design", color: "#805ad5", workspace: workspace }
]

labels_data.each do |data|
  Label.create!(**data)
end

labels = Label.all.index_by(&:name)
puts "  Created #{labels.size} labels"

# ── Projects ─────────────────────────────────────────────────────────────────

engineering = Project.create!(
  name: "Engineering",
  key: "ENG",
  description: "Core product engineering work",
  workspace: workspace
)

design = Project.create!(
  name: "Design",
  key: "DSN",
  description: "User experience and visual design",
  workspace: workspace
)

marketing = Project.create!(
  name: "Marketing",
  key: "MKT",
  description: "Marketing website and campaigns",
  workspace: workspace
)

puts "  Created #{Project.count} projects"

# ── Issues (Engineering) ─────────────────────────────────────────────────────

eng_issues = [
  {
    title: "Set up CI/CD pipeline",
    description: "Configure GitHub Actions for automated testing and deployment.",
    status: :done,
    priority: :high,
    reporter: alice,
    assignee: bob,
    project: engineering,
    labels: [ "feature" ]
  },
  {
    title: "User authentication flow",
    description: "Implement sign-up, login, and password reset using Devise.",
    status: :in_progress,
    priority: :urgent,
    reporter: alice,
    assignee: bob,
    project: engineering,
    labels: [ "feature" ]
  },
  {
    title: "Fix login page layout on mobile",
    description: "The login form overflows on screens smaller than 360px.",
    status: :todo,
    priority: :medium,
    reporter: carol,
    assignee: nil,
    project: engineering,
    labels: [ "bug", "design" ]
  },
  {
    title: "Add input validation to checkout form",
    description: "Server-side validation for credit card fields is missing.",
    status: :todo,
    priority: :high,
    reporter: bob,
    assignee: bob,
    project: engineering,
    labels: [ "bug" ]
  },
  {
    title: "Refactor payment processing module",
    description: "Extract payment logic into a service object for better testability.",
    status: :backlog,
    priority: :low,
    reporter: alice,
    assignee: nil,
    project: engineering,
    labels: [ "enhancement" ]
  },
  {
    title: "API rate limiting",
    description: "Implement rate limiting on all public API endpoints using a sliding window algorithm.",
    status: :backlog,
    priority: :medium,
    reporter: bob,
    assignee: nil,
    project: engineering,
    labels: [ "feature", "enhancement" ]
  }
]

created_eng = eng_issues.map { |attrs| Issue.create!(**attrs.except(:labels)) }
eng_issue_map = created_eng.each_with_index do |issue, idx|
  label_names = eng_issues[idx][:labels]
  label_names.each do |name|
    IssueLabel.create!(issue: issue, label: labels[name])
  end
end

puts "  Created #{created_eng.size} Engineering issues"

# ── Issues (Design) ──────────────────────────────────────────────────────────

dsn_issues = [
  {
    title: "Redesign dashboard layout",
    description: "Create a new layout for the main dashboard with better information hierarchy.",
    status: :in_progress,
    priority: :high,
    reporter: alice,
    assignee: carol,
    project: design,
    labels: [ "design" ]
  },
  {
    title: "Create component library documentation",
    description: "Document all UI components with usage examples in Storybook.",
    status: :todo,
    priority: :medium,
    reporter: carol,
    assignee: nil,
    project: design,
    labels: [ "documentation", "design" ]
  },
  {
    title: "Design system color audit",
    description: "Review and update color tokens for accessibility compliance (WCAG 2.1 AA).",
    status: :backlog,
    priority: :low,
    reporter: alice,
    assignee: carol,
    project: design,
    labels: [ "design", "enhancement" ]
  }
]

created_dsn = dsn_issues.map { |attrs| Issue.create!(**attrs.except(:labels)) }
created_dsn.each_with_index do |issue, idx|
  label_names = dsn_issues[idx][:labels]
  label_names.each do |name|
    IssueLabel.create!(issue: issue, label: labels[name])
  end
end

puts "  Created #{created_dsn.size} Design issues"

# ── Issues (Marketing) ───────────────────────────────────────────────────────

mkt_issues = [
  {
    title: "Update pricing page",
    description: "Add the new Enterprise tier pricing and feature comparison table.",
    status: :todo,
    priority: :high,
    reporter: alice,
    assignee: dave,
    project: marketing,
    labels: [ "design" ]
  },
  {
    title: "Write case study: Acme Corp migration",
    description: "Interview the team and draft a case study about their migration from Jira.",
    status: :backlog,
    priority: :medium,
    reporter: bob,
    assignee: nil,
    project: marketing,
    labels: [ "documentation" ]
  }
]

created_mkt = mkt_issues.map { |attrs| Issue.create!(**attrs.except(:labels)) }
created_mkt.each_with_index do |issue, idx|
  label_names = mkt_issues[idx][:labels]
  label_names.each do |name|
    IssueLabel.create!(issue: issue, label: labels[name])
  end
end

puts "  Created #{created_mkt.size} Marketing issues"

# ── Comments ─────────────────────────────────────────────────────────────────

Comment.create!(body: "I'll start working on this today.", issue: created_eng[1], author: bob)
Comment.create!(body: "Great, let me know if you need any help with the Devise configuration.", issue: created_eng[1], author: alice)
Comment.create!(body: "I've attached a mockup of the new layout.", issue: created_dsn[0], author: carol)
Comment.create!(body: "The mockup looks good! Can we make the sidebar collapsible?", issue: created_dsn[0], author: alice)

puts "  Created #{Comment.count} comments"

# ── Activity Events ──────────────────────────────────────────────────────────

all_created_issues = created_eng + created_dsn + created_mkt
all_created_issues.each do |iss|
  ActivityEvent.create!(
    actor: iss.reporter,
    issue: iss,
    event_type: "issue_created",
    metadata: { "title" => iss.title, "status" => iss.status, "priority" => iss.priority }
  )
end

# Add a status change event for the issue that is "in_progress"
in_progress_issue = all_created_issues.find { |i| i.status == "in_progress" }
if in_progress_issue
  ActivityEvent.create!(
    actor: in_progress_issue.assignee || in_progress_issue.reporter,
    issue: in_progress_issue,
    event_type: "status_changed",
    metadata: { "from" => "todo", "to" => "in_progress" }
  )
end

# Add comment_added events for each comment
Comment.all.each do |c|
  ActivityEvent.create!(
    actor: c.author,
    issue: c.issue,
    event_type: "comment_added",
    metadata: { "comment_id" => c.id }
  )
end

puts "  Created #{ActivityEvent.count} activity events"
puts ""
puts "Seed complete!"
