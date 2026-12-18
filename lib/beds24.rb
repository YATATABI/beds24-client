require 'active_support'
require 'active_support/core_ext'
require 'active_support/security_utils'
require 'base64'
require 'dry/monads'
require 'faraday'
require 'faraday/retry'
require 'oj'

require_relative 'beds24/version'
require_relative 'beds24/error'
require_relative 'beds24/memory_token_store'
require_relative 'beds24/memory_rate_limiter'
require_relative 'beds24/config'
require_relative 'beds24/operation'
require_relative 'beds24/authentication_middleware'
require_relative 'beds24/rate_limiter_middleware'
require_relative 'beds24/credits'
require_relative 'beds24/api_error'
require_relative 'beds24/client'
require_relative 'beds24/access_tokens/show'
require_relative 'beds24/access_tokens/upsert'
require_relative 'beds24/refresh_tokens/create'
require_relative 'beds24/bookings'
require_relative 'beds24/bookings/index'
require_relative 'beds24/bookings/show'
require_relative 'beds24/bookings/search'
require_relative 'beds24/bookings/create'
require_relative 'beds24/bookings/update'
require_relative 'beds24/bookings/recover'
require_relative 'beds24/bookings/relocate'
require_relative 'beds24/bookings/custom_fields/update'
require_relative 'beds24/bookings/dates/update'
require_relative 'beds24/bookings/guests/update'
require_relative 'beds24/bookings/invoice_items/index'
require_relative 'beds24/bookings/messages/index'
require_relative 'beds24/bookings/messages/since'
require_relative 'beds24/bookings/messages/create'
require_relative 'beds24/bookings/payments/index'
require_relative 'beds24/bookings/payments/record'
require_relative 'beds24/bookings/price/update'
require_relative 'beds24/bookings/status/update'
require_relative 'beds24/bookings/status/cancel'
require_relative 'beds24/channels/reviews/extractors/base'
require_relative 'beds24/channels/reviews/extractors/airbnb'
require_relative 'beds24/channels/reviews/extractors/booking_com'
require_relative 'beds24/channels/airbnb/reviews/index'
require_relative 'beds24/channels/booking_com/reviews/index'
require_relative 'beds24/properties/index'
require_relative 'beds24/rooms/calendars/show'
require_relative 'beds24/rooms/calendars/update'
require_relative 'beds24/webhooks'
require_relative 'beds24/webhooks/index'
require_relative 'beds24/webhooks/update'
require_relative 'beds24/webhooks/sync'
require_relative 'beds24/webhooks/verify'

module Beds24
  class << self
    # @rbs () { (Config) -> void } -> void
    def configure
      yield(config)
    end

    # @rbs () -> Config
    def config
      @config ||= Config.new
    end
  end
end
