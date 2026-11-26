RSpec.describe Beds24::Channels::Airbnb::Reviews::Index do
  include_context 'operations'

  let(:args) { { room_id: } }
  let(:room_id) { 70 }
  let(:review) do
    { id: '1234567890', overall_rating: 5, public_review: 'Great stay.', submitted_at: '2026-05-13T12:16:33Z', reviewee_response: 'Thank you!',
      category_ratings: [{ category: 'cleanliness', rating: 5, review_category_tags: [] }] }
  end

  context 'with valid arguments' do
    before do
      stub_beds24(:get, 'channels/airbnb/reviews', body: beds24_list('airbnbReview', [review, 'not a review']))

      result
    end

    it_behaves_like 'successful call', value: [
      { text: { public: 'Great stay.' }, scores: { rating: 5.0, cleanliness: 5.0 }, positive_tags: [], negative_tags: [], other_tags: [],
        review_id: '1234567890', created_at: '2026-05-13T12:16:33Z', response: 'Thank you!' }
    ]

    it 'asks for the room' do
      expect(a_beds24_request(:get, 'channels/airbnb/reviews', query: { 'roomId' => '70' })).to have_been_made.once
    end
  end

  context 'without a room id' do
    let(:room_id) { nil }
    let(:message) { 'room_id: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
