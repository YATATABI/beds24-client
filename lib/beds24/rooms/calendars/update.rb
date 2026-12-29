module Beds24
  module Rooms
    module Calendars
      # Send only the override for the inclusive date range. The effect on
      # existing prices and availability has not been verified live.
      class Update
        include Beds24::Operation

        OVERRIDES = %w[none blackout noCheckIn noCheckOut noCheckInOrCheckOut].freeze #: ::Array[::String]

        # @rbs (room_id: ::Integer, from: ::Date, to: ::Date, override: ::String) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(room_id:, from:, to:, override:)
          argument! room_id: :required if room_id.blank?
          argument! to: :invalid if to < from
          argument! override: :invalid unless OVERRIDES.include?(override)

          Success(write('inventory/rooms/calendar', { roomId: room_id, calendar: [{ from: from.iso8601, to: to.iso8601, override: }] }))
        end
      end
    end
  end
end
