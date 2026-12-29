module Beds24
  module Bookings
    module Messages
      # Beds24 filters by whole days and guarantees no order. Read all pages
      # in the supported age window or fail at the page limit. Keep undated
      # messages because we cannot tell whether they predate `since`.
      class Since
        include Beds24::Operation

        MAX_PAGES = 20

        # @rbs (?booking_id: ::Integer?, ?since: ::Time?) -> Dry::Monads::Result[::Array[untyped]]
        def call(booking_id: nil, since: nil)
          argument! since: :required if booking_id.blank? && since.nil?

          messages = [] #: ::Array[untyped]
          page = nil #: ::Integer?

          MAX_PAGES.times do
            result = Index.new.call!(booking_id:, max_age: max_age(since), page:).value!
            messages.concat(result.fetch(:results))

            page = result.fetch(:next_page)
            return Success(recent(messages, since)) if page.nil?
          end

          error! "Beds24 messages pagination exceeded #{MAX_PAGES} pages", fatal: true
        end

        private

        # @rbs (::Time? since) -> ::Integer?
        def max_age(since)
          ((Time.now - since) / 1.day).ceil.clamp(Index::MAX_AGE) if since
        end

        # @rbs (::Array[untyped] messages, ::Time? since) -> ::Array[untyped]
        def recent(messages, since)
          return messages if since.nil?

          messages.select { |message| message[:sent_at].nil? || message[:sent_at] >= since }
        end
      end
    end
  end
end
