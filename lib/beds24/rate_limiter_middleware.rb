module Beds24
  class RateLimiterMiddleware < Faraday::Middleware
    # @rbs (untyped env) -> void
    def on_request(_env)
      Beds24.config.rate_limiter.throttle!(key: options[:key].call, threshold: options[:threshold].call, interval: options[:interval])
    end
  end

  Faraday::Request.register_middleware(beds24_rate_limiter: RateLimiterMiddleware)
end
