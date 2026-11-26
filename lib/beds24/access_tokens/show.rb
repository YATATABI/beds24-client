module Beds24
  module AccessTokens
    # The scopes, owner and expiry Beds24 holds for the current slot's token.
    class Show
      include Beds24::Operation

      # @rbs () -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call
        Success(request(:get, 'authentication/details'))
      end
    end
  end
end
