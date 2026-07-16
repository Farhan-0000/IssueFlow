class IssueQuery
  PER_PAGE = 25
  MAX_PER_PAGE = 100
  SORTABLE_FIELDS = %w[created_at updated_at priority status due_date sequence_number].freeze

  attr_reader :scope, :params

  def initialize(scope, params)
    @scope = scope
    @params = params
  end

  def call
    scope
      .yield_self { |s| filter_status(s) }
      .yield_self { |s| filter_priority(s) }
      .yield_self { |s| filter_assignee(s) }
      .yield_self { |s| filter_label(s) }
      .yield_self { |s| text_search(s) }
      .yield_self { |s| apply_sort(s) }
  end

  def paginated_call
    results = call
    total = results.count
    {
      issues: results.offset(offset).limit(per_page),
      total: total,
      page: page,
      per_page: per_page,
      pages: (total.to_f / per_page).ceil
    }
  end

  private

  def filter_status(s)
    return s unless params[:status].present?
    status_val = Issue.statuses[params[:status]]
    return s unless status_val
    s.where(status: status_val)
  end

  def filter_priority(s)
    return s unless params[:priority].present?
    priority_val = Issue.priorities[params[:priority]]
    return s unless priority_val
    s.where(priority: priority_val)
  end

  def filter_assignee(s)
    return s unless params[:assignee_id].present?
    s.where(assignee_id: params[:assignee_id])
  end

  def filter_label(s)
    return s unless params[:label].present?
    label_names = params[:label].to_s.split(",").map(&:strip)
    s.joins(:labels).where(labels: { name: label_names }).distinct
  end

  def text_search(s)
    return s unless params[:search].present?
    term = "%#{Issue.sanitize_sql_like(params[:search])}%"
    s.where("title ILIKE ? OR description ILIKE ?", term, term)
  end

  def apply_sort(s)
    field = params[:sort].presence_in(SORTABLE_FIELDS) || "created_at"
    order = params[:order] == "asc" ? :asc : :desc
    s.order(field => order, id: :desc)
  end

  def page
    @page ||= [ (params[:page] || 1).to_i, 1 ].max
  end

  def per_page
    @per_page ||= [ (params[:per_page] || PER_PAGE).to_i, MAX_PER_PAGE ].min
  end

  def offset
    (page - 1) * per_page
  end
end
