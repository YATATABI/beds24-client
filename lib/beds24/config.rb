module Beds24
  class Config
    attr_accessor :credentials, :token_store, :rate_limiter, :slot_picker, :base_url, :credit_limit, :organization

    def initialize
      @base_url = BASE_URL
      @credentials = {}
      @credit_limit = CREDIT_LIMIT
      @organization = nil
      @token_store = MemoryTokenStore.new
      @rate_limiter = MemoryRateLimiter.new
      @slot_picker = ->(slots, _priority) { slots.first }
    end
  end
end
