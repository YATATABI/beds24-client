RSpec.describe Beds24::Channels::BookingCom::Reviews::Index do
  include_context 'operations'

  let(:args) { { property_id: 7, since: Time.utc(2026, 5, 1, 15) } }
  let(:review) do
    {
      review_id: 'kEW2aRxQ', reservation_id: 4_170_245_513, created_timestamp: '2026-05-13 21:16:33 +0900', last_change_timestamp: '2026-05-13 21:16:33 +0900',
      content: { language_code: 'en', headline: 'Wonderful', positive: 'Quiet street.', negative: '' },
      scoring: { review_score: 9, clean: 10, facilities: 8, location: 10, services: nil, staff: 9, value: 8 },
      reviewer: { country_code: 'se', name: 'Tim', is_genius: true },
      reply: { text: '', last_change_timestamp: nil }
    }
  end

  before do
    stub_beds24(:get, 'channels/booking/reviews', body: beds24_list('bookingReview', [review]))

    result
  end

  it_behaves_like 'successful call', value: [
    { text: { public: 'Wonderful Quiet street.' }, scores: { facilities: 4.0, location: 5.0, staff: 4.5, value: 4.0, rating: 4.5, cleanliness: 5.0 },
      review_id: 'kEW2aRxQ', channel_reservation_id: 4_170_245_513, created_at: '2026-05-13 21:16:33 +0900', response: nil }
  ]

  it 'asks for the property from the date' do
    expect(a_beds24_request(:get, 'channels/booking/reviews', query: { 'propertyId' => '7', 'from' => '2026-05-01' })).to have_been_made.once
  end
end
