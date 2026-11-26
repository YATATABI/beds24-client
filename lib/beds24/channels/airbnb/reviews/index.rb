module Beds24
  module Channels
    module Airbnb
      module Reviews
        # Beds24 relays Airbnb's own listing reviews, at most 100 for a room. A review names no booking.
        class Index
          include Beds24::Operation

          # @rbs (room_id: ::Integer) -> Dry::Monads::Result[::Array[::Hash[::Symbol, untyped]]]
          def call(room_id:)
            argument! room_id: :required if room_id.blank?

            reviews = request(:get, 'channels/airbnb/reviews', { roomId: room_id })[:data]
            return Success([]) unless reviews.is_a?(Array)

            Success(reviews.filter_map { |review| parse(review) })
          end

          private

          # @rbs (untyped review) -> ::Hash[::Symbol, untyped]?
          def parse(review)
            return unless review.is_a?(Hash)

            result = Channels::Reviews::Extractors::Airbnb.new.call(raw_review: review)
            return if result.failure?

            result.value!.merge(review_id: review[:id], created_at: review[:submitted_at], response: review[:reviewee_response].presence)
          end
        end
      end
    end
  end
end
