module Beds24
  module Bookings
    # Beds24 takes no client reference on create. Return the first non-cancelled
    # match on the first page for the room, dates and supplied fields. A match
    # need not be unique, and a miss does not prove that creation failed.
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
