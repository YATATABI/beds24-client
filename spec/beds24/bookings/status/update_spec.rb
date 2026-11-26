RSpec.describe Beds24::Bookings::Status::Update do
  include_context 'operations'

  let(:args) { { booking_id: 81, status: } }
  let(:status) { 'confirmed' }
  let(:update) { operation_stub(Beds24::Bookings::Update) }

  before do
    allow(update).to receive(:call).and_return(Success({ success: true }))

    result
  end

  it_behaves_like 'successful call', value: true

  it 'calls Beds24::Bookings::Update with the status' do
    expect(update).to have_received(:call).with(booking_id: 81, attributes: { status: 'confirmed' })
  end

  context 'with a status Beds24 does not know' do
    let(:status) { 'canceled' }
    let(:message) { 'status: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
