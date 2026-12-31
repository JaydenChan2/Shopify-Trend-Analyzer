require "test_helper"

# The real clients against a fake Net::HTTP.start: no network.
class WikimediaHttpTest < ActiveSupport::TestCase
  setup do
    @contact = ENV["WIKI_CONTACT"]
    ENV["WIKI_CONTACT"] = "test@example.com"
  end

  teardown { ENV["WIKI_CONTACT"] = @contact }

  # Runs the block with Net::HTTP.start replaced by `fake`.
  def with_http(fake)
    real = Net::HTTP.method(:start)
    Net::HTTP.define_singleton_method(:start) { |*, **| fake.call }
    yield
  ensure
    Net::HTTP.define_singleton_method(:start, real)
  end

  def ok(body)
    Net::HTTPOK.new("1.1", "200", "OK").tap { |r| r.define_singleton_method(:body) { body } }
  end

  test "every kind of connection failure becomes a WikipediaClient::Error" do
    [Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNRESET, Errno::ECONNREFUSED, EOFError,
     OpenSSL::SSL::SSLError].each do |failure|
      with_http(-> { raise failure }) do
        error = assert_raises(WikipediaClient::Error, failure.name) { WikipediaClient.new.search("mug") }
        assert_match "Couldn't connect to en.wikipedia.org", error.message
      end
    end
  end

  test "a reply that isn't JSON becomes a WikipediaClient::Error" do
    with_http(-> { ok("<html>Our servers are busy</html>") }) do
      assert_raises(WikipediaClient::Error) { WikipediaClient.new.search("mug") }
      assert_raises(WikipediaClient::Error) { WikidataClient.new.product_kinds(["Q1"]) }
    end
  end

  test "a Shopify connection failure becomes a ShopifyClient::Error" do
    shopify = ShopifyClient.new(shop: "demo.myshopify.com", client_id: "id", client_secret: "secret",
                                cache: ActiveSupport::Cache::MemoryStore.new)
    with_http(-> { raise Errno::ECONNRESET }) do
      error = assert_raises(ShopifyClient::Error) { shopify.products }
      assert_match "Couldn't connect to demo.myshopify.com", error.message
    end
  end
end
