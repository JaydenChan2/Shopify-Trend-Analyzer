require "test_helper"

class InParallelTest < ActiveSupport::TestCase
  include InParallel

  test "keeps the order, whichever finishes first" do
    assert_equal (1..9).map { |i| i * 10 }, in_parallel((1..9).to_a) { |i| sleep(0.02 / i); i * 10 }
  end

  test "an error reaches the caller, without a thread dump in the log" do
    _, log = capture_io do
      assert_raises(WikipediaClient::Error) { in_parallel([1, 2]) { |i| raise WikipediaClient::Error if i == 2 } }
    end
    assert_empty log
  end
end
