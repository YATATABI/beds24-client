module Beds24
  module Bookings
    module Status
      class Update
        include Beds24::Operation

        # @rbs (booking_id: ::Integer, status: ::String) -> Dry::Monads::Result[bool]
        def call(booking_id:, status:)
          argument! status: :invalid unless STATUSES.include?(status)

          Bookings::Update.new.call!(booking_id:, attributes: { status: })

          Success(true)
        end
      end
    end
  end
end
