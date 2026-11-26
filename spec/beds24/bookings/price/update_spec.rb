RSpec.describe Beds24::Bookings::Price::Update do
  include_context 'operations'

  let(:args) { { booking_id: 81, amount: } }
  let(:amount) { BigDecimal('4200.50') }
  let(:update) { operation_stub(Beds24::Bookings::Update) }

  before do
    allow(update).to receive(:call).and_return(Success({ success: true }))

    result
  end

  it_behaves_like 'successful call', value: true

  it 'calls Beds24::Bookings::Update with the price' do
    expect(update).to have_received(:call).with(booking_id: 81, attributes: { price: 4200.5 })
  end

  context 'with a negative amount' do
    let(:amount) { -1 }
    let(:message) { 'amount: negative' }
    let(:fatal) { true }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
