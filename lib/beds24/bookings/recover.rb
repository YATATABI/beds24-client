module Beds24
  module Bookings
    # Finds the booking a create left behind when its answer was lost. Beds24 takes no reference of ours
    # on a new booking, so the match is the room, the dates and any booking fields given.
    class Recover
      include Beds24::Operation

      # @rbs (room_id: ::Integer, arrival: ::Date, departure: ::Date, ?attributes: ::Hash[::Symbol, untyped]) -> Dry::Monads::Result[::Integer?]
      def call(room_id:, arrival:, departure:, attributes: {})
        argument! room_id: :required if room_id.blank?

        bookings = Search.new.call!(attributes: { room_id:, arrival:, departure:, status: STATUSES - [CANCELLED_STATUS] }).value!.fetch(:data, [])
        match = bookings.find do |booking|
          booking[:arrival] == arrival.iso8601 && booking[:departure] == departure.iso8601 && attributes.all? { |key, value| booking[key] == value }
        end

        Success(match&.dig(:id))
      end
    end
  end
end
