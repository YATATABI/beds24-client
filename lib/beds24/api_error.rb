module Beds24
  class ApiError < Error
    RETRYABLE_NON_DELIVERY_STATUSES = [401, 403, 429].freeze #: ::Array[::Integer]
    PERMANENT_REJECTION_STATUSES = [400, 404, 405, 409, 410, 415, 422].freeze #: ::Array[::Integer]
    USAGE_LIMIT = /Usage limit exceeded/i #: ::Regexp

    attr_reader :raw_body, :response

    # @rbs (Faraday::Response response) -> void
    def initialize(response)
      @response = response
      @raw_body = response.body

      super(error_message.to_s.presence || response.status.to_s)
    end

    # @rbs () -> ::Integer
    def status
      @response.status
    end

    # The envelope's own code: the HTTP status, or a Beds24 number such as 1000 (IP not whitelisted).
    # @rbs () -> ::Integer?
    def code
      Integer(@raw_body[:code], exception: false) if @raw_body.is_a?(Hash)
    end

    # Seconds until the credit window resets, when Beds24 sent them.
    # @rbs () -> ::Integer?
    def retry_after
      Integer(@response.headers[CREDIT_HEADERS.fetch(:resets_in)], exception: false) if @response.respond_to?(:headers)
    end

    # @rbs () -> bool
    def throttled?
      status == 429 || USAGE_LIMIT.match?(message)
    end

    # A write answered with `success: false` on at least one of the items sent.
    # @rbs () -> bool
    def refused_items?
      items.any? { |item| item[:success] == false }
    end

    # Beds24 saves what it can: a booking is created although one of its info items was refused,
    # and the other items of the request are saved whatever happened to this one.
    # @rbs () -> bool
    def partially_applied?
      items.any? { |item| item[:success] != false || item[:new].present? || item[:modified].present? }
    end

    # @rbs () -> bool
    def retryable_non_delivery?
      throttled? || RETRYABLE_NON_DELIVERY_STATUSES.include?(status)
    end

    # @rbs () -> bool
    def permanent_rejection?
      return !partially_applied? if refused_items?

      !throttled? && PERMANENT_REJECTION_STATUSES.include?(status)
    end

    # @rbs () -> bool
    def transient?
      retryable_non_delivery? || status == 408 || status >= 500
    end

    private

    # @rbs () -> ::Array[::Hash[::Symbol, untyped]]
    def items
      @raw_body.is_a?(Array) ? @raw_body.grep(Hash) : []
    end

    # @rbs () -> untyped
    def error_message
      return item_messages.join(', ').presence || @raw_body if @raw_body.is_a?(Array)
      return @raw_body unless @raw_body.is_a?(Hash)

      @raw_body[:error].presence || @raw_body[:code]
    end

    # @rbs () -> ::Array[::String]
    def item_messages
      items.flat_map { |item| Array.wrap(item[:errors]) }.filter_map { |error| error[:message].presence if error.is_a?(Hash) }
    end
  end
end
