RSpec.describe Beds24::Bookings::Recover do
  include_context 'operations'

  let(:args) { { room_id: 70, arrival: Date.new(2026, 6, 1), departure: Date.new(2026, 6, 4), attributes: { custom1: 'core-42' } } }
  let(:search) { operation_stub(Beds24::Bookings::Search) }
  let(:bookings) do
    [
      { id: 80, arrival: '2026-06-01', departure: '2026-06-04', custom1: 'core-41' },
      { id: 81, arrival: '2026-06-01', departure: '2026-06-04', custom1: 'core-42' }
    ]
  end

  before do
    allow(search).to receive(:call).and_return(Success({ data: bookings }))

    result
  end

  it_behaves_like 'successful call', value: 81

  it 'searches the room and dates among the bookings that are not cancelled' do
    expect(search).to have_received(:call).with(
      attributes: { room_id: 70, arrival: Date.new(2026, 6, 1), departure: Date.new(2026, 6, 4), status: %w[confirmed request new black inquiry] }
    )
  end

  context 'when no booking carries the fields' do
    let(:bookings) { super().first(1) }

    it_behaves_like 'successful call', value: nil
  end
end
