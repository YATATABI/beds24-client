RSpec.describe Beds24::Bookings::Payments::Index do
  include_context 'operations'

  let(:args) { { booking_id: 81 } }
  let(:invoice_items) { operation_stub(Beds24::Bookings::InvoiceItems::Index) }
  let(:payment) { { id: 2, type: 'payment', amount: 1000, description: 'Stripe pi_1' } }

  before { allow(invoice_items).to receive(:call).with(booking_id: 81).and_return(Success([{ id: 1, type: 'charge', amount: 4200 }, payment])) }

  it_behaves_like 'successful call', value: -> { [payment] }
end
