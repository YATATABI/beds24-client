module Beds24
  module Channels
    module BookingCom
      module Reviews
        # At most 100 reviews made on or after `since`. `channel_reservation_id` is Booking.com's
        # reservation number, which a Beds24 booking carries as `apiReference`.
        class Index
          include Beds24::Operation

          # @rbs (property_id: ::Integer, since: ::Date | ::Time) -> Dry::Monads::Result[::Array[::Hash[::Symbol, untyped]]]
          def call(property_id:, since:)
            argument! property_id: :required if property_id.blank?
            argument! since: :required if since.blank?

            reviews = request(:get, 'channels/booking/reviews', { propertyId: property_id, from: since.to_date.iso8601 })[:data]
            return Success([]) unless reviews.is_a?(Array)

            Success(reviews.filter_map { |review| parse(review) })
          end

          private

          # @rbs (untyped review) -> ::Hash[::Symbol, untyped]?
          def parse(review)
            return unless review.is_a?(Hash)

            result = Channels::Reviews::Extractors::BookingCom.new.call(raw_review: review)
            return if result.failure?

            result.value!.merge(
              review_id: review[:review_id],
              channel_reservation_id: review[:reservation_id],
              created_at: review[:created_timestamp],
              response: review.dig(:reply, :text).presence
            )
          end
        end
      end
    end
  end
end
