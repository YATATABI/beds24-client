module Beds24
  module Bookings
    # Beds24 has no conversation of its own: a booking's messages are its thread.
    # Reading and sending them needs the bookings-personal scope.
    module Messages
      SOURCES = %w[host guest internalNote system].freeze #: ::Array[::String]

      class Index
        include Beds24::Operation

        INVALID_RESPONSE = 'Beds24 messages response has an unexpected shape.'.freeze #: ::String
        MAX_AGE = 1..999 #: ::Range[::Integer]

        # Without `booking_id` the messages of every booking are returned. `max_age` is in days.
        # @rbs (?booking_id: ::Integer?, ?max_age: ::Integer?, ?source: ::String?, ?page: ::Integer?) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(booking_id: nil, max_age: nil, source: nil, page: nil)
          argument! max_age: :invalid unless max_age.nil? || MAX_AGE.cover?(max_age)
          argument! source: :invalid unless source.nil? || SOURCES.include?(source)
          argument! page: :invalid if page && page < 1

          body = request(:get, 'bookings/messages', { bookingId: booking_id, maxAge: max_age, source:, page: }.compact)
          error! INVALID_RESPONSE unless body.is_a?(Hash) && body[:data].is_a?(Array)

          Success({ results: body[:data].map { |message| normalize(message) }, next_page: next_page(body, page) })
        end

        private

        # @rbs (::Hash[::Symbol, untyped] body, ::Integer? page) -> ::Integer?
        def next_page(body, page)
          (page || 1) + 1 if body.dig(:pages, :nextPageExists)
        end

        # @rbs (::Hash[::Symbol, untyped] message) -> ::Hash[::Symbol, untyped]
        def normalize(message)
          {
            id: message.fetch(:id),
            booking_id: message[:bookingId],
            source: message[:source],
            body: message[:message] || '',
            read: message[:read],
            sent_at: Beds24.parse_time(message[:time]),
            author_owner_id: message[:authorOwnerId],
            attachment: attachment(message)
          }
        end

        # `data` is the file as Beds24 sends it, Base64 encoded.
        # @rbs (::Hash[::Symbol, untyped] message) -> ::Hash[::Symbol, untyped]?
        def attachment(message)
          return if message[:attachment].blank?

          { name: message[:attachmentName], media_type: message[:attachmentMimeType] || 'application/octet-stream', data: message[:attachment] }
        end
      end
    end
  end
end
