module Beds24
  module Rooms
    module Calendars
      # Beds24 returns ranges of days that share the same values, and only for a room that has prices.
      # It lists no blocks: a closed day shows as no availability or as a blackout.
      class Show
        include Beds24::Operation

        BLACKOUT = 'blackout'.freeze #: ::String
        NO_CHECK_IN = %w[noCheckIn noCheckInOrCheckOut].freeze #: ::Array[::String]
        NO_CHECK_OUT = %w[noCheckOut noCheckInOrCheckOut].freeze #: ::Array[::String]
        PRICE_RULES = 1..16 #: ::Range[::Integer]
        # Beds24 returns an empty calendar unless told which values to include.
        INCLUDES = { includeNumAvail: true, includeMinStay: true, includeMaxStay: true, includeOverride: true, includePrices: true }.freeze

        # Without `price_rule`, prefer the first positive daily price, falling back to the first price present.
        # @rbs (room_id: ::Integer, start_date: ::Date, end_date: ::Date, ?price_rule: ::Integer?) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(room_id:, start_date:, end_date:, price_rule: nil)
          argument! room_id: :required if room_id.blank?
          argument! end_date: :invalid if end_date <= start_date
          argument! price_rule: :invalid if price_rule && !PRICE_RULES.cover?(price_rule)

          body = request(:get, 'inventory/rooms/calendar', { roomId: room_id, startDate: start_date.iso8601, endDate: end_date.iso8601, **INCLUDES })
          room = (body[:data] || []).find { |row| row[:roomId].to_s == room_id.to_s }
          price_key = price_rule ? :"price#{price_rule}" : nil

          Success(normalize_calendar(room&.dig(:calendar) || [], start_date..end_date, price_key))
        end

        private

        # @rbs (::Array[::Hash[::Symbol, untyped]] calendar, ::Range[::Date] period, ::Symbol? price_key) -> ::Hash[::Symbol, untyped]
        def normalize_calendar(calendar, period, price_key)
          @days = days(calendar, period)
          available, unavailable = @days.values.partition { |day| free?(day) || available_for_checkout?(day) }

          {
            available: available.map { |day| day_attributes(day, price_key, check_in: available_for_checkin?(day), check_out: available_for_checkout?(day)) },
            unavailable: unavailable.map { |day| day_attributes(day, price_key, check_in: false, check_out: false, blocked_as: blocked_as(day)) }
          }
        end

        # @rbs (::Array[::Hash[::Symbol, untyped]] calendar, ::Range[::Date] period) -> ::Hash[::Date, ::Hash[::Symbol, untyped]]
        def days(calendar, period)
          calendar.each_with_object({}) do |entry, days|
            (entry[:from].to_date..entry[:to].to_date).each do |date|
              days[date] = entry.except(:from, :to).merge(date:) if period.cover?(date)
            end
          end.sort.to_h
        end

        # @rbs (::Hash[::Symbol, untyped] day) -> bool
        def free?(day)
          day[:numAvail].to_i.positive? && day[:override] != BLACKOUT
        end

        # @rbs (::Hash[::Symbol, untyped] day) -> bool
        def available_for_checkin?(day)
          free?(day) && NO_CHECK_IN.exclude?(day[:override])
        end

        # Unless an override forbids it, a sold-out day can end a stay if
        # the previous night was free or is missing from the calendar.
        # @rbs (::Hash[::Symbol, untyped] day) -> bool
        def available_for_checkout?(day)
          return false if day[:override] == BLACKOUT || NO_CHECK_OUT.include?(day[:override])

          previous = @days[day[:date].prev_day]
          previous.nil? || free?(previous)
        end

        # @rbs (::Hash[::Symbol, untyped] day) -> ::Array[::Symbol]
        def blocked_as(day)
          [(:blackout if day[:override] == BLACKOUT), (:no_availability unless day[:numAvail].to_i.positive?)].compact
        end

        # @rbs (::Hash[::Symbol, untyped] day, ::Symbol? price_key, **untyped) -> ::Hash[::Symbol, untyped]
        def day_attributes(day, price_key, **attributes)
          { date: day[:date].iso8601, price: day_price(day, price_key), min_nights: day[:minStay], max_nights: day[:maxStay], units: day[:numAvail], **attributes }
        end

        # @rbs (::Hash[::Symbol, untyped] day, ::Symbol? price_key) -> untyped
        def day_price(day, price_key)
          return day[price_key] if price_key

          prices = PRICE_RULES.filter_map { |rule| day[:"price#{rule}"] }
          prices.find { |price| price.to_f.positive? } || prices.first
        end
      end
    end
  end
end
