require "test_helper"

class DiscoverControllerTest < ActionDispatch::IntegrationTest
  SURGE = [1000] * 40 + [5000, 6000, 7000, 7500, 7000, 6800, 6500] # onset 7 weeks before the end

  setup do
    ApplicationController::RATE_LIMIT_STORE.clear
    DiscoverController.wikipedia_client = FakeWikipedia.new(
      top: ->(_date) { [["Fidget spinner", 300_000], ["M&M's", 50_000]] },
      series: { "Fidget spinner" => SURGE },
      items: { "Fidget spinner" => ["Fidget spinner", "Q1"], "M&M's" => ["M&M's", "Q3"] }
    )
    DiscoverController.wikidata_client = FakeWikidata.new("Q1" => ["toy"], "Q3" => ["food"])
  end

  teardown do
    DiscoverController.wikipedia_client = nil
    DiscoverController.wikidata_client = nil
  end

  test "shows the top products by momentum as ranked cards" do
    get discover_path(inline: 1)
    assert_response :success
    assert_select ".product-card", 2
    assert_select ".product-card .product-title", "Fidget spinner"
    assert_select ".product-card .rank", "#1"
    assert_select ".product-card .momentum", /× last week vs the 8 before/
    assert_select ".product-card .pill", "toy"
    assert_select ".product-card a.card-open[href^=?]", "/trend?"
    assert_select ".steady-list li", 0
    assert_select ".banner.info", /most-read English Wikipedia articles/
    assert_select ".banner.info", /ranked by momentum/
  end

  test "no store mapping on Discover: no fix forms" do
    get discover_path(inline: 1)
    assert_select "details.fix", 0
    assert_select ".product-card .article a[href^=?]", "https://en.wikipedia.org/wiki/"
  end

  test "replays carry the date and the hindsight tally" do
    get discover_path(as_of: "2017-06-12", inline: 1)
    assert_select ".banner.info", /Replay as of Jun 12, 2017/
    assert_select ".pill-accent", /Jun 12, 2017/
  end

  test "an empty week says so instead of showing nothing" do
    DiscoverController.wikipedia_client = FakeWikipedia.new
    get discover_path(inline: 1)
    assert_select ".empty-state", /No products on the most-read list in these four weeks/
  end

  test "a Wikipedia outage shows a banner, not a crash" do
    broken = FakeWikipedia.new
    def broken.top_articles(_date) = raise(WikipediaClient::Error, "HTTP 503")
    DiscoverController.wikipedia_client = broken
    get discover_path(inline: 1)
    assert_response :success
    assert_select ".banner.critical", /HTTP 503/
  end

  test "loading results is rate limited per visitor, the page itself isn't" do
    30.times { get discover_results_path }
    assert_response :success
    get discover_results_path
    assert_response :too_many_requests
    get discover_path(inline: 1)
    assert_response :too_many_requests, "the no-JS version does the same work"
    get discover_path
    assert_response :success
  end

  test "the nav links to Discover" do
    get root_path
    assert_select ".nav-links a[href=?]", discover_path
  end

  test "the Discover shell renders at once and loads results after" do
    get discover_path
    assert_select ".lazy[data-lazy-src=?]", discover_results_path
    assert_select ".product-card", 0
    get discover_results_path
    assert_select ".product-card .product-title", "Fidget spinner"
    assert_select ".site-nav", 0
  end
end
