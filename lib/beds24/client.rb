module Beds24
  extend Dry::Monads::Result::Mixin

  BASE_URL = 'https://api.beds24.com/v2/'.freeze #: ::String
  TIMEOUT = 20 #: ::Integer
  RETRIES = 3 #: ::Integer
  ZONED_TIME = /(?:Z|[+-]\d{2}:?\d{2})\z/i #: ::Regexp

  # Beds24 creates and updates through POST, so only reads are sent again. A used-up credit window
  # stays shut for up to 5 minutes: a 429 is returned at once instead of being retried.
  RETRY_OPTIONS = {
    interval: 1.0,
    interval_randomness: 0.5,
    backoff_factor: 2,
    retry_statuses: [502, 503, 504],
    exceptions: [*Faraday::Retry::Middleware::DEFAULT_EXCEPTIONS, Faraday::ConnectionFailed],
    methods: %i[get]
  }.freeze #: ::Hash[::Symbol, untyped]

  # @rbs (?url: ::String, ?skip_auth: bool, ?timeout: ::Integer, ?retries: ::Integer) -> Faraday::Connection
  def self.connection(url: config.base_url, skip_auth: false, timeout: TIMEOUT, retries: RETRIES)
    # Beds24 reads a list as a repeated key (`id=1&id=2`), not as `id[]=1`.
    Faraday.new(url:, request: { params_encoder: Faraday::FlatParamsEncoder }) do |builder|
      builder.request :beds24_authentication unless skip_auth

      builder.request :json
      builder.request :retry, RETRY_OPTIONS.merge(max: retries)

      builder.request :beds24_rate_limiter, interval: CREDIT_INTERVAL, threshold: -> { current_slot[:credit_limit] }, key: -> { rate_limit_key } unless skip_auth

      builder.response :json, parser_options: { symbolize_names: true, mode: :rails, decoder: [Oj, :load] }
      builder.options[:timeout] = timeout
    end
  end

  # `params` is the query of a GET or DELETE and the JSON body of a POST or PATCH; `query` adds a query to the latter.
  # @rbs (::Symbol | ::String request_method, ::String path, ?untyped params, ?query: ::Hash[::Symbol, untyped]?, ?retries: ::Integer, ?timeout: ::Integer) -> untyped
  def self.do_request(request_method, path, params = nil, query: nil, retries: RETRIES, timeout: TIMEOUT)
    Fiber[:beds24__slot] = pick_slot(current_priority)

    response = connection(timeout:, retries:).public_send(request_method, path, params.presence) do |request|
      request.params.update(query) if query.present?
    end
    Fiber[:beds24__credits] = credits(response)

    successful_response?(response) ? Success(response) : Failure(ApiError.new(response))
  end

  # @rbs (::Symbol priority) { (?) -> untyped } -> untyped
  def self.with_priority(priority, &block)
    previous_priority = current_priority
    Fiber[:beds24__priority] = priority
    block.call
  ensure
    Fiber[:beds24__priority] = previous_priority
  end

  # @rbs () -> ::Symbol
  def self.current_priority
    Fiber[:beds24__priority] || :default
  end

  # @rbs () -> slot
  def self.current_slot
    Fiber[:beds24__slot] || token_slots(current_priority).first
  end

  # Beds24 counts credits per account, so slots naming the same `account` share one window.
  # @rbs () -> ::Symbol
  def self.rate_limit_key
    :"beds24_http_limit_#{current_slot[:account]}"
  end

  # @rbs (?::Symbol priority) -> ::Array[slot]
  def self.token_slots(priority = current_priority)
    creds = Array.wrap(config.credentials[priority])

    creds.each_with_index.map do |cred, index|
      key = creds.one? ? priority.to_s : "#{priority}_#{index}"

      {
        key:,
        refresh_token: cred[:refresh_token],
        token: cred[:token],
        account: (cred[:account] || key).to_s,
        credit_limit: cred[:credit_limit] || config.credit_limit
      }
    end
  end

  # @rbs () -> ::String?
  def self.webhook_key
    config.credentials[:webhook_key]
  end

  # @rbs (::Symbol priority) -> slot
  def self.pick_slot(priority)
    slots = token_slots(priority)
    return slots.fetch(0) if slots.one?

    config.slot_picker.call(slots, priority)
  end

  # A write answers 201 with one result per item sent, and marks a refused item `success: false`.
  # @rbs (Faraday::Response response) -> bool
  def self.successful_response?(response)
    return false unless response.success?

    case (body = response.body)
    when Hash then body[:success] != false
    when Array then body.none? { |item| item.is_a?(Hash) && item[:success] == false }
    else true
    end
  end

  # Beds24 sends ISO 8601 timestamps; one without an offset is read as UTC.
  # @rbs (::String? value) -> ::Time?
  def self.parse_time(value)
    return if value.blank?
    return Time.iso8601(value) if ZONED_TIME.match?(value)

    ActiveSupport::TimeZone['UTC'].parse(value)&.utc
  end

  # @rbs (::StandardError error) -> bool
  def self.retryable_read?(error)
    return true if error.is_a?(Faraday::TimeoutError) || error.is_a?(Faraday::ConnectionFailed)

    error.is_a?(ApiError) && error.transient?
  end

  # @rbs (::StandardError error) -> bool
  def self.unapplied?(error)
    return true if error.is_a?(Beds24::ThrottledError)

    error.is_a?(ApiError) && (error.retryable_non_delivery? || error.permanent_rejection?)
  end

  # @rbs (::StandardError error) -> bool
  def self.delivery_unknown?(error)
    (error.is_a?(ApiError) || error.is_a?(Faraday::Error)) && !unapplied?(error)
  end

  # @rbs () -> ::String
  def self.auth_token
    AccessTokens::Upsert.new.call!.value!.access_token
  end
end
