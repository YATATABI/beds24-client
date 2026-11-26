module Beds24
  module Bookings
    module InvoiceItems
      # An item is a `charge` or a `payment`. Reading them needs the bookings-financial scope.
      class Index
        include Beds24::Operation

        INVALID_RESPONSE = 'Beds24 invoice items response has an unexpected shape.'.freeze #: ::String

        # @rbs (booking_id: ::Integer) -> Dry::Monads::Result[::Array[::Hash[::Symbol, untyped]]]
        def call(booking_id:)
          items = Show.new.call!(booking_id:, include: [:invoice_items]).value![:invoiceItems]
          error! INVALID_RESPONSE unless items.is_a?(Array)

          Success(items)
        end
      end
    end
  end
end
