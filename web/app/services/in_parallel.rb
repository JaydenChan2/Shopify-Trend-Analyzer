# Runs a block on every item, a few at a time (the calls are network waits), and
# returns the results in order. An error is raised in the caller, like a normal map.
module InParallel
  LIMIT = 4 # Wikidata's query service allows 5 concurrent queries per client

  private

  def in_parallel(items)
    items.each_slice(LIMIT).flat_map do |group|
      threads = group.map do |item|
        Thread.new do
          Thread.current.report_on_exception = false # #value raises it below; don't log it twice
          yield item
        end
      end
      threads.map(&:value)
    end
  end
end
