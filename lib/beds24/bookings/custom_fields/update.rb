module Beds24
  module Bookings
    module CustomFields
      # A booking has ten free-text fields, `custom1` to `custom10`.
      class Update
        include Beds24::Operation

        FIELDS = (1..10).map { |number| :"custom#{number}" }.freeze #: ::Array[::Symbol]
        MAX_LENGTH = 1000 #: ::Integer

        # @rbs (booking_id: ::Integer, custom_fields: ::Hash[::Symbol, ::String?]) -> Dry::Monads::Result[bool]
        def call(booking_id:, custom_fields:)
          argument! custom_fields: :required if custom_fields.blank?
          argument! custom_fields: :invalid unless custom_fields.all? { |field, value| FIELDS.include?(field) && value.to_s.length <= MAX_LENGTH }

          Bookings::Update.new.call!(booking_id:, attributes: custom_fields)

          Success(true)
        end
      end
    end
  end
end
