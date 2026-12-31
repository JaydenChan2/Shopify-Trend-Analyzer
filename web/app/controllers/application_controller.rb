class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  EARLIEST_AS_OF = Date.new(2016, 2, 1) # need ~26 weeks of data (from 2015-07) for a baseline

  # Counters for Rails' `rate_limit`. In memory: one Puma process on Render, and it keeps
  # working in tests (where Rails.cache is a null store).
  RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new(size: 8.megabytes)

  # For the fragments app.js loads. A replay date nobody has asked for yet means dozens
  # of Wikimedia calls, so cap them per visitor (IP). app.js shows its "Try again" button.
  FRAGMENT_LIMIT = { to: 30, within: 1.minute, store: RATE_LIMIT_STORE, name: "fragments",
                     with: -> { render plain: "Too many requests in a minute. Try again shortly.", status: :too_many_requests } }.freeze

  private

  # ?as_of=YYYY-MM-DD for replays (dashboard and Discover).
  # Returns [date, error_message_or_nil]. Falls back to today on bad input.
  def parse_as_of(raw)
    return [Date.current, nil] if raw.blank?

    date = Date.iso8601(raw.to_s)
    if date > Date.current
      [Date.current, "as_of can't be in the future; showing today."]
    elsif date < EARLIEST_AS_OF
      [Date.current, "as_of must be on or after #{EARLIEST_AS_OF}; showing today."]
    else
      [date, nil]
    end
  rescue ArgumentError # Date::Error, or a string too long to be a date
    [Date.current, "Couldn't read as_of=#{raw.to_s.truncate(40)} (use YYYY-MM-DD); showing today."]
  end
end
