const STATUS_LABELS = {
  backlog: 'Backlog',
  todo: 'Todo',
  in_progress: 'In Progress',
  done: 'Done',
  cancelled: 'Cancelled',
}

export default function BoardColumn({ status, issues, onDrop, children, isDragOver, onDragOver, onDragLeave }) {
  function handleDragOver(e) {
    e.preventDefault()
    e.dataTransfer.dropEffect = 'move'
    onDragOver?.(status)
  }

  function handleDragLeave(e) {
    if (!e.currentTarget.contains(e.relatedTarget)) {
      onDragLeave?.(status)
    }
  }

  function handleDrop(e) {
    e.preventDefault()
    try {
      const data = JSON.parse(e.dataTransfer.getData('text/plain'))
      onDrop(data.issueId, data.fromStatus, status)
    } catch {
      // ignore malformed drag data
    }
  }

  return (
    <div
      className={`board-column ${isDragOver ? 'drag-over' : ''}`}
      onDragOver={handleDragOver}
      onDragLeave={handleDragLeave}
      onDrop={handleDrop}
    >
      <div className="column-header">
        <span className="column-title">{STATUS_LABELS[status] || status}</span>
        <span className="column-count">{issues.length}</span>
      </div>
      <div className="column-issues">
        {issues.length === 0 && (
          <div className="column-empty">No issues</div>
        )}
        {children}
      </div>
    </div>
  )
}
