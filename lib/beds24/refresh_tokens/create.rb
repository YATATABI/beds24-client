module Beds24
  module RefreshTokens
    # Trades an invite code for a refresh token. The code is made in the Beds24 control panel, carries the
    # scopes and works once, within 24 hours. Beds24 drops a refresh token left unused for 30 days.
    class Create
      include Beds24::Operation

      # @rbs (invite_code: ::String, ?device_name: ::String?) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(invite_code:, device_name: nil)
        argument! invite_code: :required, fatal: true if invite_code.blank?

        response = Beds24.connection(skip_auth: true, retries: 0).get('authentication/setup', nil, { code: invite_code, deviceName: device_name }.compact)
        raise ApiError, response unless Beds24.successful_response?(response) && response.body.is_a?(Hash) && response.body[:refreshToken].present?

        Success(response.body.slice(:refreshToken, :token, :expiresIn))
      end
    end
  end
end
