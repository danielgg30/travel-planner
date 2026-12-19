module Paginatable
  DEFAULT_PER_PAGE = 10

  private

  def paginate(scope, per_page: DEFAULT_PER_PAGE)
    total_count = scope.count
    total_pages = [ (total_count.to_f / per_page).ceil, 1 ].max
    page = params[:page].to_s.to_i
    page = 1 if page < 1
    page = total_pages if page > total_pages

    @pagination = {
      page: page,
      per_page: per_page,
      total_count: total_count,
      total_pages: total_pages
    }

    scope.limit(per_page).offset((page - 1) * per_page)
  end
end
