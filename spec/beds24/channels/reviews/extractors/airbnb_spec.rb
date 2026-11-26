RSpec.describe Beds24::Channels::Reviews::Extractors::Airbnb do
  include_context 'operations'

  let(:args) { { raw_review: } }
  let(:raw_review) do
    {
      id: '1234567890',
      overall_rating: 4,
      public_review: 'Lovely house, slow wifi.',
      private_feedback: 'The wifi kept dropping.',
      category_ratings: [
        { category: 'cleanliness', rating: 5, review_category_tags: %w[GUEST_REVIEW_HOST_POSITIVE_SPOTLESS_FURNITURE] },
        { category: 'accuracy', rating: 3, review_category_tags: %w[GUEST_REVIEW_HOST_NEGATIVE_SLOW_WIFI HOST_REVIEW_OTHER] },
        { category: 'location', rating: nil }
      ]
    }
  end

  it_behaves_like 'successful call', value: {
    text: { public: 'Lovely house, slow wifi.', private: 'The wifi kept dropping.' },
    scores: { rating: 4.0, cleanliness: 5.0, accuracy: 3.0 },
    positive_tags: ['spotless_furniture'],
    negative_tags: ['slow_wifi'],
    other_tags: ['host_review_other']
  }

  context 'without category ratings' do
    let(:raw_review) { { overall_rating: 5, public_review: 'Great.' } }

    it_behaves_like 'successful call', value: { text: { public: 'Great.' }, scores: { rating: 5.0 }, positive_tags: [], negative_tags: [], other_tags: [] }
  end

  context 'without a review' do
    let(:raw_review) { {} }
    let(:message) { 'raw_review: required' }
    let(:fatal) { true }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
