module Beds24
  module Bookings
    class Relocate
      include Beds24::Operation

      # @rbs (booking_id: ::Integer, room_id: ::Integer, ?unit_id: ::Integer?) -> Dry::Monads::Result[bool]
      def call(booking_id:, room_id:, unit_id: nil)
        argument! room_id: :required if room_id.blank?

        Update.new.call!(booking_id:, attributes: { roomId: room_id, unitId: unit_id }.compact)

        Success(true)
      end
    end
  end
end
