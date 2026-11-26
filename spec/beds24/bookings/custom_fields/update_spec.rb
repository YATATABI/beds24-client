RSpec.describe Beds24::Bookings::CustomFields::Update do
  include_context 'operations'

  let(:args) { { booking_id: 81, custom_fields: } }
  let(:custom_fields) { { custom1: 'core-42', custom10: nil } }
  let(:update) { operation_stub(Beds24::Bookings::Update) }

  before do
    allow(update).to receive(:call).and_return(Success({ success: true }))

    result
  end

  it_behaves_like 'successful call', value: true

  it 'calls Beds24::Bookings::Update with the fields' do
    expect(update).to have_received(:call).with(booking_id: 81, attributes: custom_fields)
  end

  context 'with a field Beds24 does not have' do
    let(:custom_fields) { { custom11: 'x' } }
    let(:message) { 'custom_fields: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
