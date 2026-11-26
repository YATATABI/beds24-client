RSpec.describe Beds24::Bookings::Update do
  include_context 'operations'

  let(:args) { { booking_id:, attributes: } }
  let(:booking_id) { 81 }
  let(:attributes) { { lastName: 'Apple', infoItems: [{ code: 'LOCK', text: '4711' }] } }
  let(:saved) { { success: true, modified: { id: 81, lastName: 'Apple' } } }

  context 'with valid arguments' do
    before do
      stub_beds24(:post, 'bookings', body: [saved])

      result
    end

    it_behaves_like 'successful call', value: -> { saved }

    it 'posts the fields under the booking id' do
      expect(a_beds24_request(:post, 'bookings', body: [attributes.merge(id: 81)])).to have_been_made.once
    end
  end

  context 'without a booking id' do
    let(:booking_id) { nil }
    let(:message) { 'booking_id: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end

  context 'without attributes' do
    let(:attributes) { {} }
    let(:message) { 'attributes: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
