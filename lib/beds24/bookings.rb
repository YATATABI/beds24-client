module Beds24
  module Bookings
    CANCELLED_STATUS = 'cancelled'.freeze #: ::String
    # `black` is a blocked period, not a stay.
    STATUSES = %w[confirmed request new cancelled black inquiry].freeze #: ::Array[::String]
    INCLUDES = {
      invoice_items: :includeInvoiceItems,
      info_items: :includeInfoItems,
      guests: :includeGuests,
      booking_group: :includeBookingGroup
    }.freeze #: ::Hash[::Symbol, ::Symbol]

    # @rbs (::Array[::Symbol]? names) -> ::Hash[::Symbol, bool]?
    def self.includes(names)
      names = Array.wrap(names)
      return unless names.all? { |name| INCLUDES.key?(name) }

      names.to_h { |name| [INCLUDES.fetch(name), true] }
    end
  end
end
