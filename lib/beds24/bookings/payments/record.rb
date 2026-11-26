module Beds24
  module Bookings
    module Payments
      # Adds a payment line to the booking's invoice. Beds24 stamps it with the time it is saved
      # and adds a second line when the same payment is sent twice.
      class Record
        include Beds24::Operation

        DESCRIPTION_MAX_LENGTH = 250 #: ::Integer
        STATUS_MAX_LENGTH = 50 #: ::Integer

        # @rbs (booking_id: ::Integer, attributes: ::Hash[::Symbol, untyped]) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(booking_id:, attributes:)
          argument! attributes: :required if attributes.blank?
          argument! amount: :required if attributes[:amount].blank?
          argument! amount: :must_be_positive if attributes[:amount] <= 0
          argument! description: :required if attributes[:description].blank?
          argument! description: :invalid if attributes[:description].length > DESCRIPTION_MAX_LENGTH
          argument! status: :invalid if attributes[:status].to_s.length > STATUS_MAX_LENGTH

          Bookings::Update.new.call!(booking_id:, attributes: { invoiceItems: [payment(attributes)] })
        end

        private

        # @rbs (::Hash[::Symbol, untyped] attributes) -> ::Hash[::Symbol, untyped]
        def payment(attributes)
          { type: TYPE, amount: attributes[:amount].to_f, description: attributes[:description], status: attributes[:status] }.compact
        end
      end
    end
  end
end
