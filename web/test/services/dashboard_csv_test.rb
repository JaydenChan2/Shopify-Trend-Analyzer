require "test_helper"

class DashboardCsvTest < ActiveSupport::TestCase
  def row(titles, **fields)
    ProductTrend::Row.new(products: titles.map { |t| { title: t } }, article: "Snowboard", recent: [2900, 3000],
                          result: LiveLabel::Result.new(label: "No surge detected", reason: "Steady."), **fields)
  end

  def parse(*rows) = CSV.parse(DashboardCsv.generate(rows), headers: true)

  test "one line per product, even when they share a card" do
    table = parse(row(["Board, blue", "Board \"Pro\""]))
    assert_equal ["Board, blue", "Board \"Pro\""], table["Product"]
    assert_equal ["3000", "3000"], table["Views last week"]
    assert_equal ["Snowboard"], table["Wikipedia article"].uniq
  end

  test "a call has its confidence and surge week" do
    result = LiveLabel::Result.new(label: "Likely spike", confidence: 0.734, reason: "Fading.", onset_week: Date.new(2017, 4, 10))
    line = parse(row(["Spinner"], result: result)).first
    assert_equal ["Likely spike", "73%", "2017-04-10"], line.values_at("Label", "Confidence", "Surge began")
  end

  test "a failed lookup is a line that says why" do
    line = parse(row(["Mug"], result: nil, error: "HTTP 503", article: nil, recent: nil)).first
    assert_equal ["Error", "HTTP 503"], line.values_at("Label", "Why")
  end

  test "a title can't run as a spreadsheet formula" do
    assert_equal ["'=HYPERLINK(\"http://x\")", "'@SUM(1)", "Mug"], parse(row(["=HYPERLINK(\"http://x\")", "@SUM(1)", "Mug"]))["Product"]
  end
end
