module Paginatable
  extend ActiveSupport::Concern

  PER_PAGE = 10

  private

  def paginate(scope, per_page: PER_PAGE)
    page = [params[:page].to_i, 1].max
    per_page = [per_page.to_i, 1].max

    total = scope.count
    records = scope.offset((page - 1) * per_page).limit(per_page)

    {
      records: records,
      current_page: page,
      per_page: per_page,
      total_count: total,
      total_pages: (total.to_f / per_page).ceil,
      prev_page: page > 1 ? page - 1 : nil,
      next_page: page < (total.to_f / per_page).ceil ? page + 1 : nil
    }
  end
end
