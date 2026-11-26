RSpec.describe Beds24::Bookings::Dates::Update do
  include_context 'operations'

  let(:args) { { booking_id: 81, arrival:, departure:, arrival_time: '15:00' } }
  let(:arrival) { Date.new(2026, 6, 1) }
  let(:departure) { Date.new(2026, 6, 4) }
  let(:update) { operation_stub(Beds24::Bookings::Update) }

  before do
    allow(update).to receive(:call).and_return(Success({ success: true }))

    result
  end

  it_behaves_like 'successful call', value: true

  it 'calls Beds24::Bookings::Update with the dates' do
    expect(update).to have_received(:call).with(booking_id: 81, attributes: { arrival: '2026-06-01', departure: '2026-06-04', arrivalTime: '15:00' })
  end

  context 'with only a departure' do
    let(:args) { { booking_id: 81, departure: } }

    it 'sends that field alone' do
      expect(update).to have_received(:call).with(booking_id: 81, attributes: { departure: '2026-06-04' })
    end
  end

  context 'when the departure is not after the arrival' do
    let(:departure) { arrival }
    let(:message) { 'departure: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end

  context 'without any field' do
    let(:args) { { booking_id: 81 } }
    let(:message) { 'attributes: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
