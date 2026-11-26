RSpec.describe Beds24::Bookings::InvoiceItems::Index do
  include_context 'operations'

  let(:args) { { booking_id: 81 } }
  let(:show) { operation_stub(Beds24::Bookings::Show) }
  let(:items) { [{ id: 1, type: 'charge', amount: 4200, qty: 1, lineTotal: 4200 }, { id: 2, type: 'payment', amount: 1000 }] }
  let(:booking) { { id: 81, invoiceItems: items } }

  before do
    allow(show).to receive(:call).and_return(Success(booking))

    result
  end

  it_behaves_like 'successful call', value: -> { items }

  it 'reads the booking with its invoice items' do
    expect(show).to have_received(:call).with(booking_id: 81, include: [:invoice_items])
  end

  context 'when the token may not read invoices' do
    let(:booking) { { id: 81 } }
    let(:message) { 'Beds24 invoice items response has an unexpected shape.' }

    it_behaves_like 'failed call', failure_class: Beds24::Error
  end
end
