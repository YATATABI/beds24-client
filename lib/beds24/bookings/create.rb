module Beds24
  module Bookings
    # Beds24 prices nothing it is sent: pass `price`, `invoiceItems` or `actions: { autoInvoiceItemCharge: true }`.
    # The webhook stays silent for an API booking unless `actions: { allowWebhooks: true }` is sent.
    class Create
      include Beds24::Operation

      REQUIRED_ATTRIBUTE_KEYS = %i[roomId arrival departure].freeze #: ::Array[::Symbol]

      # @rbs (attributes: ::Hash[::Symbol, untyped]) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(attributes:)
        argument! attributes: :required if attributes.blank?
        argument! id: :invalid if attributes.key?(:id)

        REQUIRED_ATTRIBUTE_KEYS.each do |key|
          argument! key => :required if attributes[key].blank?
        end

        Success(write('bookings', attributes, timeout: 60))
      end
    end
  end
end
