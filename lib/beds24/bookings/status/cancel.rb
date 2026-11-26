module Beds24
  module Bookings
    module Status
      # Beds24 takes no reason and no cancelling party: it derives `subStatus` itself.
      class Cancel
        include Beds24::Operation

        # @rbs (booking_id: ::Integer) -> Dry::Monads::Result[bool]
        def call(booking_id:)
          Update.new.call!(booking_id:, status: CANCELLED_STATUS)

          Success(true)
        end
      end
    end
  end
end
