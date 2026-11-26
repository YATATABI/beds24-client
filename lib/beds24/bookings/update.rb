module Beds24
  module Bookings
    # Only the fields sent change. A nested `infoItems` or `invoiceItems` entry is added without an id,
    # changed with its id and fields, and deleted when it carries its id alone.
    class Update
      include Beds24::Operation

      # @rbs (booking_id: ::Integer, attributes: ::Hash[::Symbol, untyped]) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(booking_id:, attributes:)
        argument! booking_id: :required if booking_id.blank?
        argument! attributes: :required if attributes.blank?

        Success(write('bookings', { **attributes, id: booking_id }))
      end
    end
  end
end
