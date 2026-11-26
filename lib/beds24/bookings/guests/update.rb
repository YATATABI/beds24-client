module Beds24
  module Bookings
    module Guests
      # Beds24 counts adults and children only. Names and contact details are booking fields: see Bookings::Update.
      class Update
        include Beds24::Operation

        COUNT = 0..99 #: ::Range[::Integer]

        # @rbs (booking_id: ::Integer, ?adults: ::Integer?, ?children: ::Integer?) -> Dry::Monads::Result[bool]
        def call(booking_id:, adults: nil, children: nil)
          attributes = { numAdult: adults, numChild: children }.compact
          argument! attributes: :required if attributes.empty?
          argument! adults: :invalid unless adults.nil? || COUNT.cover?(adults)
          argument! children: :invalid unless children.nil? || COUNT.cover?(children)

          Bookings::Update.new.call!(booking_id:, attributes:)

          Success(true)
        end
      end
    end
  end
end
