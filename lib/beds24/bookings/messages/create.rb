module Beds24
  module Bookings
    module Messages
      # Reaches the guest through the booking's channel, so it works for channel bookings only.
      # Each call sends a new message: a repeat is a duplicate.
      class Create
        include Beds24::Operation

        # Airbnb takes JPEG, PNG and GIF, Booking.com JPEG and PNG, Vrbo all four.
        MEDIA_TYPES = %w[image/jpeg image/png image/gif application/pdf].freeze #: ::Array[::String]

        # `attachment` is `{ name:, media_type:, content: }`, with `content` the file's bytes.
        # @rbs (booking_id: ::Integer, body: ::String, ?attachment: ::Hash[::Symbol, ::String]?) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(booking_id:, body:, attachment: nil)
          argument! booking_id: :required, fatal: true if booking_id.blank?
          argument! body: :required, fatal: true if body.blank?
          validate_attachment!(attachment) if attachment

          Success(write('bookings/messages', { bookingId: booking_id, message: body, **attachment_attributes(attachment) }))
        end

        private

        # @rbs (::Hash[::Symbol, ::String] attachment) -> void
        def validate_attachment!(attachment)
          argument! attachment: :invalid, fatal: true if attachment[:name].blank? || attachment[:content].blank?
          argument! attachment: :unsupported_media_type, fatal: true unless MEDIA_TYPES.include?(attachment[:media_type])
        end

        # @rbs (::Hash[::Symbol, ::String]? attachment) -> ::Hash[::Symbol, ::String]
        def attachment_attributes(attachment)
          return {} if attachment.nil?

          { attachment: Base64.strict_encode64(attachment[:content]), attachmentName: attachment[:name], attachmentMimeType: attachment[:media_type] }
        end
      end
    end
  end
end
