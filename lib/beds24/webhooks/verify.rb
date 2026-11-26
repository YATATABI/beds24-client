module Beds24
  module Webhooks
    # Beds24 sends the configured header back on every delivery. The body carries no signature and
    # no nonce, so a captured delivery can be replayed: read the booking back before trusting its content.
    class Verify
      include Beds24::Operation

      RACK_HEADER = "HTTP_#{HEADER.upcase.tr('-', '_')}".freeze #: ::String

      # @rbs (headers: untyped) -> Dry::Monads::Result[bool]
      def call(headers:)
        argument! headers: :required if headers.nil?
        error! 'Beds24 webhook key is not configured' if Beds24.webhook_key.blank?

        key = headers[HEADER] || headers[HEADER.downcase] || headers[RACK_HEADER]
        error! 'Missing Beds24 webhook key header' if key.blank?
        error! 'Beds24 webhook key does not match' unless ActiveSupport::SecurityUtils.secure_compare(key.to_s, Beds24.webhook_key)

        Success(true)
      end
    end
  end
end
