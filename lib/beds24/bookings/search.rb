module Beds24
  module Bookings
    # Without a date filter Beds24 returns upcoming bookings only, and without `status` it leaves the
    # cancelled ones out. It does not say whether the From and To bounds are inclusive: a Range's ends are sent as given.
    class Search
      include Beds24::Operation

      FILTER_MAPPINGS = {
        status: { field: :status, values: STATUSES },
        filter: { field: :filter, values: %w[arrivals departures new current] },
        channel: { field: :channel },
        property_id: { field: :propertyId },
        room_id: { field: :roomId },
        master_id: { field: :masterId },
        api_reference: { field: :apiReference },
        search: { field: :searchString },
        arrival: { field: :arrival, range: :date },
        departure: { field: :departure, range: :date },
        booked_at: { field: :bookingTime, range: :datetime },
        modified_at: { field: :modified, range: :datetime }
      }.freeze

      # @rbs (attributes: ::Hash[::Symbol, untyped], ?include: ::Array[::Symbol], ?page: ::Integer?) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(attributes:, include: [], page: nil)
        argument! attributes: :required if attributes.blank?
        argument! attributes: :invalid unless attributes.keys.all? { |name| FILTER_MAPPINGS.key?(name) }
        argument! include: :invalid unless (includes = Bookings.includes(include))
        argument! page: :invalid if page && page < 1

        attributes.each { |key, value| validate_filter!(key, value) }

        Success(request(:get, 'bookings', { **filters(attributes), **includes, page: }.compact).slice(:data, :count, :pages))
      end

      private

      # @rbs (::Symbol key, untyped value) -> void
      def validate_filter!(key, value)
        mapping = FILTER_MAPPINGS.fetch(key)

        if value.is_a?(Range)
          argument! key => :invalid unless mapping[:range] && (value.begin || value.end)
        elsif value.blank? || mapping[:range] == :datetime
          argument! key => (value.blank? ? :required : :invalid)
        elsif mapping[:values]
          argument! key => :invalid unless Array.wrap(value).all? { |item| mapping[:values].include?(item) }
        end
      end

      # @rbs (::Hash[::Symbol, untyped] attributes) -> ::Hash[::Symbol, untyped]
      def filters(attributes)
        attributes.each_with_object({}) do |(key, value), query|
          mapping = FILTER_MAPPINGS.fetch(key)
          next query[mapping[:field]] = bound(mapping[:range], value) unless value.is_a?(Range)

          query[:"#{mapping[:field]}From"] = bound(mapping[:range], value.begin)
          query[:"#{mapping[:field]}To"] = bound(mapping[:range], value.end)
        end.compact
      end

      # Beds24 reads booking and modification times as UTC without an offset.
      # @rbs (::Symbol? kind, untyped value) -> untyped
      def bound(kind, value)
        return value if value.nil? || kind.nil?

        kind == :date ? value.strftime('%Y-%m-%d') : value.utc.strftime('%Y-%m-%dT%H:%M:%S')
      end
    end
  end
end
