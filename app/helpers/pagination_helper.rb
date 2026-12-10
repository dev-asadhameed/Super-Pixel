module PaginationHelper
  def pagination(page)
    return unless page.previous? || page.next?

    tag.nav(class: "pagination") do
      safe_join([
        (link_to("← Previous", url_for(request.query_parameters.merge(page: page.number - 1))) if page.previous?),
        tag.span("Page #{page.number}", class: "muted"),
        (link_to("Next →", url_for(request.query_parameters.merge(page: page.number + 1))) if page.next?)
      ].compact)
    end
  end
end
