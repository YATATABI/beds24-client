module Beds24
  module Bookings
    module Dates
      class Update
        include Beds24::Operation

        # `arrival_time` is free text on Beds24, such as "15:00".
        # @rbs (booking_id: ::Integer, ?arrival: ::Date?, ?departure: ::Date?, ?arrival_time: ::String?) -> Dry::Monads::Result[bool]
        def call(booking_id:, arrival: nil, departure: nil, arrival_time: nil)
          attributes = { arrival: arrival&.iso8601, departure: departure&.iso8601, arrivalTime: arrival_time }.compact
          argument! attributes: :required if attributes.empty?
          argument! departure: :invalid if arrival && departure && departure <= arrival

          Bookings::Update.new.call!(booking_id:, attributes:)

          Success(true)
        end
      end
    end
  end
end
