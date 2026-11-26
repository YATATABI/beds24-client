module Beds24
  module Bookings
    # Guest details sit on the booking itself; money comes with `include: [:invoice_items]`.
    class Show
      include Beds24::Operation

      # @rbs (booking_id: ::Integer, ?include: ::Array[::Symbol]) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(booking_id:, include: [])
        argument! booking_id: :required if booking_id.blank?

        booking = Index.new.call!(booking_ids: [booking_id], include:).value!.find { |row| row[:id].to_s == booking_id.to_s }
        error! "Booking #{booking_id} not found on Beds24", fatal: true unless booking

        Success(booking)
      end
    end
  end
end
