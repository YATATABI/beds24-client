RSpec.describe 'Beds24 messages APIs' do
  let(:booking_id) { 96_791_524 }

  describe 'Bookings::Messages::Index', vcr: { cassette_name: 'bookings/messages_index' } do
    it 'normalizes live messages and parses UTC timestamps' do
      result = Beds24::Bookings::Messages::Index.new.call(booking_id:, max_age: 7)

      expect(result).to be_success_monad
      expect(result.value!).to eq(
        results: [
          {
            id: 178_591_248,
            booking_id:,
            source: 'internalNote',
            body: 'Internal test note',
            read: nil,
            sent_at: Time.utc(2026, 11, 26, 11, 43, 16),
            author_owner_id: 178_780,
            attachment: nil
          }
        ],
        next_page: nil
      )
      expect(Beds24.last_credits).to eq(remaining: 71.3, resets_in: 141, cost: 1.0)
    end
  end

  describe 'Bookings::Messages::Since', vcr: { cassette_name: 'bookings/messages_since' } do
    it 'fetches recent messages since the given timestamp' do
      travel_to Time.utc(2026, 11, 26, 11, 43, 20) do
        result = Beds24::Bookings::Messages::Since.new.call(booking_id:, since: Time.utc(2026, 11, 24, 11, 43, 19))

        expect(result).to be_success_monad
        expect(result.value!).to match([hash_including(id: 178_591_248, body: 'Internal test note', sent_at: Time.utc(2026, 11, 26, 11, 43, 16))])
      end
    end
  end

  describe 'Bookings::Messages::Create', vcr: { cassette_name: 'bookings/messages_create_direct_refused' } do
    it 'fails with ApiError when sending a guest message on a direct booking' do
      result = Beds24::Bookings::Messages::Create.new.call(booking_id:, body: 'Hello from host')

      expect(result).to be_failure
      expect(result.failure).to be_a(Beds24::ApiError).and have_attributes(
        status: 201, message: 'message could not be saved', refused_items?: true, partially_applied?: false, permanent_rejection?: true
      )
      expect(Beds24.unapplied?(result.failure)).to be(true)
    end
  end
end
