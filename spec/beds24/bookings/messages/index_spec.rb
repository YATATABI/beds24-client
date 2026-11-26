RSpec.describe Beds24::Bookings::Messages::Index do
  include_context 'operations'

  let(:args) { { booking_id: 81, max_age: 3, page: } }
  let(:page) { nil }
  let(:messages) do
    [
      { id: 501, bookingId: 81, roomId: 70, propertyId: 7, time: '2026-03-01T10:15:30Z', read: false, source: 'guest', message: 'What is the door code?' },
      { id: 502, bookingId: 81, time: '2026-03-01T11:00:00Z', read: true, source: 'host', authorOwnerId: 12, message: 'See the map',
        attachment: 'aGVsbG8=', attachmentName: 'map.png', attachmentMimeType: 'image/png' }
    ]
  end

  context 'with valid arguments' do
    before do
      stub_beds24(:get, 'bookings/messages', body: beds24_list('message', messages, next_page:))

      result
    end

    let(:next_page) { false }

    it_behaves_like 'successful call', value: -> {
      {
        results: [
          { id: 501, booking_id: 81, source: 'guest', body: 'What is the door code?', read: false, sent_at: Time.utc(2026, 3, 1, 10, 15, 30), author_owner_id: nil,
            attachment: nil },
          { id: 502, booking_id: 81, source: 'host', body: 'See the map', read: true, sent_at: Time.utc(2026, 3, 1, 11), author_owner_id: 12,
            attachment: { name: 'map.png', media_type: 'image/png', data: 'aGVsbG8=' } }
        ],
        next_page: nil
      }
    }

    it 'filters by booking and age' do
      expect(a_beds24_request(:get, 'bookings/messages', query: { 'bookingId' => '81', 'maxAge' => '3' })).to have_been_made.once
    end

    context 'when Beds24 has another page' do
      let(:page) { 2 }
      let(:next_page) { true }

      it_behaves_like 'successful call', value_containing: -> { hash_including(next_page: 3) }
    end
  end

  context 'with an unknown source' do
    let(:args) { { source: 'internalNotes' } }
    let(:message) { 'source: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
