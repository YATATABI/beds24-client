module Beds24
  module Webhooks
    # Sets the property's booking webhook, with the `webhook_key` header when a key is configured.
    class Update
      include Beds24::Operation

      # @rbs (property_id: ::Integer, url: ::String, ?version: ::String) -> Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(property_id:, url:, version: DEFAULT_VERSION)
        argument! property_id: :required if property_id.blank?
        argument! url: :required if url.blank?
        argument! version: :invalid unless VERSIONS.include?(version)

        Success(write('properties', { id: property_id, webhooks: Webhooks.settings(url:, version:) }))
      end
    end
  end
end
