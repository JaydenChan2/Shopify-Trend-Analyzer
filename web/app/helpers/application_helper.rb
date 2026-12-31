module ApplicationHelper
  REPO_URL = "https://github.com/JaydenChan2/Shopify-Trend-Analyzer".freeze
  GITHUB_ICON = '<svg viewBox="0 0 16 16" width="17" height="17" aria-hidden="true" fill="currentColor"><path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.013 8.013 0 0016 8c0-4.42-3.58-8-8-8z"/></svg>'.html_safe.freeze

  DEFAULT_DESCRIPTION = "Spike or Stay is a Shopify app that labels surging products as a likely spike or a " \
                        "likely stayer, from six weeks of Wikipedia interest, and shows why. Backtested on 16 past trends."

  def page_title
    content_for(:title).presence || "Spike or Stay"
  end

  def page_description
    content_for(:description).presence || DEFAULT_DESCRIPTION
  end

  # The page without replay or UI params (?as_of, ?inline), so replays point at their page.
  # /trend keeps its article, since that's what the page is about.
  def canonical_url
    query = request.path == trend_path && params[:article].present? ? "?#{{ article: params[:article].to_s }.to_query}" : ""
    "#{request.base_url}#{request.path}#{query}"
  end

  # The one date format for people: "Nov 6, 2017". (ISO stays for ?as_of= in URLs
  # and the technical "as_of = 2017-12-31" display.)
  def human_date(date)
    date.strftime("%b %-d, %Y")
  end

  # "May 29 – Jun 4, 2017" (the year once when both ends share it).
  def human_week_range(first, last)
    start = first.year == last.year ? first.strftime("%b %-d") : human_date(first)
    "#{start} – #{human_date(last)}"
  end
end
