module Beds24
  module Webhooks
    # One row per property, with the webhook Beds24 holds for it.
    class Index
      include Beds24::Operation

      MAX_PAGES = 20

      # @rbs (?property_ids: ::Array[::Integer]?) -> Dry::Monads::Result[::Array[::Hash[::Symbol, untyped]]]
      def call(property_ids: nil)
        properties = [] #: ::Array[untyped]

        (1..MAX_PAGES).each do |page|
          body = request(:get, 'properties', { id: property_ids, page: (page if page > 1) }.compact_blank)
          properties.concat(body[:data] || [])

          return Success(properties.map { |property| summary(property) }) unless body.dig(:pages, :nextPageExists)
        end

        error! "Beds24 properties pagination exceeded #{MAX_PAGES} pages"
      end

      private

      # @rbs (::Hash[::Symbol, untyped] property) -> ::Hash[::Symbol, untyped]
      def summary(property)
        { property_id: property.fetch(:id), **(property[:webhooks] || {}) }
      end
    end
  end
end
