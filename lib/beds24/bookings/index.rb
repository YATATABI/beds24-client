module Beds24
  module Bookings
    # Unknown ids are silently absent from the response. Looking up by id returns past bookings
    # without a date filter; every status is asked for because Beds24 leaves cancelled bookings out otherwise.
    class Index
      include Beds24::Operation

      TAKE = 100 #: ::Integer # One page of bookings

      # @rbs (booking_ids: ::Array[::Integer], ?include: ::Array[::Symbol]) -> Dry::Monads::Result[::Array[::Hash[::Symbol, untyped]]]
      def call(booking_ids:, include: [])
        argument! booking_ids: :required if booking_ids.blank?
        argument! booking_ids: :invalid if booking_ids.size > TAKE
        argument! include: :invalid unless (includes = Bookings.includes(include))

        Success(request(:get, 'bookings', { id: booking_ids, status: STATUSES, **includes })[:data] || [])
      end
    end
  end
end
