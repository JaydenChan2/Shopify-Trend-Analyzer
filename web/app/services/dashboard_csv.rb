# The dashboard as a spreadsheet: one line per product, so grouped products each get theirs.
module DashboardCsv
  HEADERS = ["Product", "Label", "Confidence", "Why", "Surge began", "Views last week", "Wikipedia article"].freeze

  module_function

  def generate(rows)
    CSV.generate do |csv|
      csv << HEADERS
      rows.each do |row|
        row.products.each { |product| csv << line(row, product) }
      end
    end
  end

  def line(row, product)
    result = row.result
    [safe(product[:title]), row.error ? "Error" : result.label,
     result&.confidence && "#{(result.confidence * 100).round}%",
     safe(row.error || result.reason), result&.onset_week, row.recent&.last, safe(row.article)]
  end

  # Spreadsheets run cells that start like a formula, and titles come from the store:
  # a leading ' makes them plain text.
  def safe(text)
    text.to_s.match?(/\A[=+\-@\t\r]/) ? "'#{text}" : text
  end
end
