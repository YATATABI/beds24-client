RSpec.describe Beds24::Bookings::Relocate do
  include_context 'operations'

  let(:args) { { booking_id: 81, room_id:, unit_id: 2 } }
  let(:room_id) { 71 }
  let(:update) { operation_stub(Beds24::Bookings::Update) }

  before do
    allow(update).to receive(:call).and_return(Success({ success: true }))

    result
  end

  it_behaves_like 'successful call', value: true

  it 'calls Beds24::Bookings::Update with the room and unit' do
    expect(update).to have_received(:call).with(booking_id: 81, attributes: { roomId: 71, unitId: 2 })
  end

  context 'without a room id' do
    let(:room_id) { nil }
    let(:message) { 'room_id: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
