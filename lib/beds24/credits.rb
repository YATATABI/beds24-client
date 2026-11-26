module Beds24
  # Beds24 grants every account 100 credits per 5 minutes unless it bought more.
  CREDIT_LIMIT = 100 #: ::Integer
  CREDIT_INTERVAL = 5.minutes #: untyped
  CREDIT_HEADERS = {
    limit: 'X-FiveMinCreditLimit',
    remaining: 'X-FiveMinCreditLimit-Remaining',
    resets_in: 'X-FiveMinCreditLimit-ResetsIn',
    cost: 'X-RequestCost'
  }.freeze #: ::Hash[::Symbol, ::String]

  # The credits Beds24 reported on the last response of this fiber.
  # @rbs () -> ::Hash[::Symbol, ::Integer?]?
  def self.last_credits
    Fiber[:beds24__credits]
  end

  # @rbs (Faraday::Response response) -> ::Hash[::Symbol, ::Integer?]
  def self.credits(response)
    CREDIT_HEADERS.transform_values { |header| Integer(response.headers[header], exception: false) }
  end
end
