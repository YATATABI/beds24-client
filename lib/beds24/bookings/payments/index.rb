module Beds24
  module Bookings
    module Payments
      TYPE = 'payment'.freeze #: ::String

      # Beds24 keeps payments as invoice items of type `payment`.
      class Index
        include Beds24::Operation

        # @rbs (booking_id: ::Integer) -> Dry::Monads::Result[::Array[::Hash[::Symbol, untyped]]]
        def call(booking_id:)
          Success(InvoiceItems::Index.new.call!(booking_id:).value!.select { |item| item[:type] == TYPE })
        end
      end
    end
  end
end
