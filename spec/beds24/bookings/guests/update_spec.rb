RSpec.describe Beds24::Bookings::Guests::Update do
  include_context 'operations'

  let(:args) { { booking_id: 81, adults:, children: 1 } }
  let(:adults) { 2 }
  let(:update) { operation_stub(Beds24::Bookings::Update) }

  before do
    allow(update).to receive(:call).and_return(Success({ success: true }))

    result
  end

  it_behaves_like 'successful call', value: true

  it 'calls Beds24::Bookings::Update with the counts' do
    expect(update).to have_received(:call).with(booking_id: 81, attributes: { numAdult: 2, numChild: 1 })
  end

  context 'with more adults than Beds24 takes' do
    let(:adults) { 100 }
    let(:message) { 'adults: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
