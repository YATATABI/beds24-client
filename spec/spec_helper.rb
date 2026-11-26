require 'beds24'
require 'vcr'
require 'webmock/rspec'
require 'active_support/testing/time_helpers'

Dir[File.expand_path('support/**/*.rb', __dir__)].each { |file| require file }

Time.zone = 'UTC'

# Beds24 reads a list as a repeated key, which WebMock would otherwise collapse to its last value.
WebMock::Config.instance.query_values_notation = :flat_array

BEDS24_TEST_CREDENTIALS = {
  default: [
    { refresh_token: 'test-default-0-refresh-token' },
    { refresh_token: 'test-default-1-refresh-token' }
  ],
  high: [{ refresh_token: 'test-high-0-refresh-token' }],
  webhook_key: 'test-webhook-key'
}.freeze

VCR.configure do |config|
  config.cassette_library_dir = File.expand_path('fixtures/cassettes', __dir__)
  config.hook_into :webmock
  config.configure_rspec_metadata!
  config.default_cassette_options = {
    allow_unused_http_interactions: false,
    match_requests_on: %i[method uri body]
  }

  # Beds24 carries its credentials in the `token`, `refreshToken` and `code` request headers and answers a mint with the token.
  config.filter_sensitive_data('[BEDS24_TOKEN]') { |interaction| interaction.request.headers['Token']&.first }
  config.filter_sensitive_data('[BEDS24_REFRESH_TOKEN]') { |interaction| interaction.request.headers['Refreshtoken']&.first }
  config.filter_sensitive_data('[BEDS24_INVITE_CODE]') { |interaction| interaction.request.headers['Code']&.first }
  config.before_record do |interaction|
    interaction.response.body = interaction.response.body.gsub(/"(token|refreshToken)":\s*"[^"]+"/, '"\1":"[BEDS24_TOKEN]"')
  end
end

RSpec.configure do |config|
  config.expect_with(:rspec) { |c| c.syntax = :expect }
  config.disable_monkey_patching!
  config.include ActiveSupport::Testing::TimeHelpers
  config.include Dry::Monads[:result]

  config.after { travel_back }

  config.before do
    # do_request leaves its slot and credits on the fiber.
    %i[beds24__slot beds24__priority beds24__credits].each { |key| Fiber[key] = nil }

    Beds24.configure do |beds24|
      beds24.base_url = Beds24::BASE_URL
      beds24.credentials = BEDS24_TEST_CREDENTIALS
      beds24.credit_limit = Beds24::CREDIT_LIMIT
      beds24.organization = nil
      beds24.token_store = Beds24::MemoryTokenStore.new
      beds24.rate_limiter = Beds24::MemoryRateLimiter.new
      beds24.slot_picker = ->(slots, _priority) { slots.first }

      Beds24.token_slots.each do |slot|
        beds24.token_store.save(slot_key: slot[:key], access_token: 'test-access-token', expires_at: Time.now + 3600)
      end
    end
  end
end
