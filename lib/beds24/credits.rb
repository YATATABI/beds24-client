module Beds24
  # Beds24 grants every account 100 credits per 5 minutes unless it bought more.
  CREDIT_LIMIT = 100 #: ::Integer
  CREDIT_INTERVAL = 5.minutes #: untyped
  CREDIT_HEADERS = {
    remaining: 'X-Five-Min-Limit-Remaining',
    resets_in: 'X-Five-Min-Limit-Resets-In',
    cost: 'X-Request-Cost'
  }.freeze #: ::Hash[::Symbol, ::String]

  # Credit headers from the last do_request response on this fiber, not from direct token requests.
  # @rbs () -> credits?
  def self.last_credits
    Fiber[:beds24__credits]
  end

  # @rbs (Faraday::Response response) -> credits
  def self.credits(response)
    {
      remaining: Float(response.headers[CREDIT_HEADERS.fetch(:remaining)], exception: false),
      resets_in: Integer(response.headers[CREDIT_HEADERS.fetch(:resets_in)], exception: false),
      cost: Float(response.headers[CREDIT_HEADERS.fetch(:cost)], exception: false)
    }
  end
end
