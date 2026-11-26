module Beds24
  module Bookings
    module Price
      # Sets the booking's `price` field. The invoice is a separate list: see Bookings::InvoiceItems::Index.
      class Update
        include Beds24::Operation

        MAX = 99_999_999.99 #: ::Float

        # @rbs (booking_id: ::Integer, amount: ::Integer | ::Float | ::BigDecimal) -> Dry::Monads::Result[bool]
        def call(booking_id:, amount:)
          argument! amount: :negative, fatal: true if amount.negative?
          argument! amount: :invalid, fatal: true if amount > MAX

          Bookings::Update.new.call!(booking_id:, attributes: { price: amount.to_f })

          Success(true)
        end
      end
    end
  end
end
