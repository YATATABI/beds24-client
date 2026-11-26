module Beds24
  module AccessTokens
    class Upsert
      include Beds24::Operation

      PATH = 'authentication/token'.freeze #: ::String
      MINT_INTERVAL = 1.minute #: untyped
      REFRESH_WINDOW = 10.minutes #: untyped

      # @rbs (?force: bool) -> Dry::Monads::Result[untyped]
      def call(force: false)
        slot = Beds24.current_slot
        error! 'Beds24 credentials are not configured', fatal: true if slot.nil?
        # A long life token is sent as it is: Beds24 never refreshes it and keeps it alive while it is used.
        return Success(MemoryTokenStore::Token.new(access_token: slot[:token])) if slot[:token].present?

        token = store.read(slot[:key])
        return Success(token) if token && !force && token.expires_at > REFRESH_WINDOW.from_now

        Success(mint_or_fallback(slot, token))
      end

      private

      def store
        Beds24.config.token_store
      end

      # Minting spends the account's credits, so it is throttled per slot. A failed or throttled mint
      # keeps the stored token while that one is still valid.
      # @rbs (Beds24::slot slot, untyped token) -> untyped
      def mint_or_fallback(slot, token)
        mint(slot)
      rescue Beds24::Error, Faraday::Error => e
        token || raise(e)
      end

      # @rbs (Beds24::slot slot) -> untyped
      def mint(slot)
        error! "Beds24 refresh token is not configured for #{slot[:key]}", fatal: true if slot[:refresh_token].blank?

        Beds24.config.rate_limiter.throttle!(key: :"beds24_token_mint_#{slot[:key]}", threshold: 1, interval: MINT_INTERVAL)

        body = fetch(slot[:refresh_token])

        store.save(slot_key: slot[:key], access_token: body[:token], expires_at: body[:expiresIn].to_i.seconds.from_now)
      end

      # @rbs (::String refresh_token) -> ::Hash[::Symbol, untyped]
      def fetch(refresh_token)
        response = Beds24.connection(skip_auth: true, retries: 0).get(PATH, nil, { refreshToken: refresh_token })
        raise ApiError, response unless Beds24.successful_response?(response) && response.body.is_a?(Hash) && response.body[:token].present?

        response.body
      end
    end
  end
end
