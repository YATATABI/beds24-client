module Beds24
  # Beds24 calls one unsigned booking webhook per property. When configured,
  # `webhook_key` goes in a custom header. Verify requires that key; it does
  # not authenticate the body or detect replays.
  module Webhooks
    HEADER = 'X-Beds24-Webhook-Key'.freeze #: ::String
    # `one` sends a GET without a body; the two `two…` versions POST the booking as JSON.
    VERSIONS = %w[one twoNoPersonalData twoWithPersonalData].freeze #: ::Array[::String]
    DEFAULT_VERSION = 'twoWithPersonalData'.freeze #: ::String

    # @rbs () -> ::String?
    def self.custom_header
      "#{HEADER}: #{Beds24.webhook_key}" if Beds24.webhook_key.present?
    end

    # The property's `webhooks` settings. A custom header already set there is left alone when no key is configured.
    # @rbs (url: ::String, version: ::String) -> ::Hash[::Symbol, ::String]
    def self.settings(url:, version:)
      { url:, version:, customHeader: custom_header }.compact
    end
  end
end
