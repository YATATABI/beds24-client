module Beds24
  module Properties
    # A property holds room types (`roomTypes`), and a room type holds `qty` units. Bookings, prices and
    # availability hang on the room type's id, which the rest of the API calls `roomId`.
    class Index
      include Beds24::Operation

      INCLUDES = {
        all_rooms: :includeAllRooms,
        offers: :includeOffers,
        pictures: :includePictures,
        price_rules: :includePriceRules,
        unit_details: :includeUnitDetails,
        upsell_items: :includeUpsellItems
      }.freeze #: ::Hash[::Symbol, ::Symbol]
      TEXTS = %w[all property roomType].freeze #: ::Array[::String]

      # `texts` picks the texts and `languages` their languages ("all" or two-letter codes).
      # @rbs (?property_ids: ::Array[::Integer]?, ?room_ids: ::Array[::Integer]?, ?include: ::Array[::Symbol], ?texts: ::Array[::String]?, ?languages: ::Array[::String]?, ?page: ::Integer?) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(property_ids: nil, room_ids: nil, include: [], texts: nil, languages: nil, page: nil)
        argument! include: :invalid unless include.all? { |name| INCLUDES.key?(name) }
        argument! texts: :invalid unless Array.wrap(texts).all? { |text| TEXTS.include?(text) }
        argument! page: :invalid if page && page < 1

        query = { id: property_ids, roomId: room_ids, includeTexts: texts, includeLanguages: languages, page:, **include.to_h { |name| [INCLUDES.fetch(name), true] } }

        Success(request(:get, 'properties', query.compact_blank).slice(:data, :count, :pages))
      end
    end
  end
end
