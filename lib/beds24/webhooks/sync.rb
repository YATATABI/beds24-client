module Beds24
  module Webhooks
    class Sync
      include Beds24::Operation

      # @rbs (url: ::String, ?property_ids: ::Array[::Integer]?, ?version: ::String) -> Dry::Monads::Result[::Hash[::Symbol, ::Array[::Integer]]]
      def call(url:, property_ids: nil, version: DEFAULT_VERSION)
        argument! url: :required if url.blank?
        argument! version: :invalid unless VERSIONS.include?(version)

        webhooks = Index.new.call!(property_ids:).value!

        Success(webhooks.group_by { |webhook| reconcile(webhook, url, version) }.transform_values { |group| group.pluck(:property_id) })
      end

      private

      # @rbs (::Hash[::Symbol, untyped] webhook, ::String url, ::String version) -> ::Symbol
      def reconcile(webhook, url, version)
        return :unchanged if Webhooks.settings(url:, version:).all? { |key, value| webhook[key].to_s.strip == value }

        Update.new.call!(property_id: webhook.fetch(:property_id), url:, version:)
        webhook[:url].blank? ? :created : :updated
      end
    end
  end
end
