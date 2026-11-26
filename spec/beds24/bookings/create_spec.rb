RSpec.describe Beds24::Bookings::Create do
  include_context 'operations'

  let(:args) { { attributes: } }
  let(:attributes) { { roomId: 70, status: 'confirmed', arrival: '2026-06-01', departure: '2026-06-04', numAdult: 2, firstName: 'Tim', lastName: 'Apple', price: 4200 } }

  context 'with valid arguments' do
    let(:saved) { { success: true, new: { id: 81, roomId: 70 } } }

    before do
      stub_beds24(:post, 'bookings', body: [saved])

      result
    end

    it_behaves_like 'successful call', value: -> { saved }

    it 'posts the booking as the only item' do
      expect(a_beds24_request(:post, 'bookings', body: [attributes])).to have_been_made.once
    end
  end

  context 'when Beds24 refuses the booking' do
    let(:message) { 'Room not found' }

    before { stub_beds24(:post, 'bookings', body: [{ success: false, errors: [{ field: 'roomId', message: }] }]) }

    it_behaves_like 'failed call', failure_class: Beds24::ApiError

    it 'proves nothing was saved' do
      expect(Beds24.unapplied?(result.failure)).to be(true)
    end
  end

  context 'without a required attribute' do
    let(:attributes) { super().except(:departure) }
    let(:message) { 'departure: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end

  context 'with an id' do
    let(:attributes) { super().merge(id: 81) }
    let(:message) { 'id: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
