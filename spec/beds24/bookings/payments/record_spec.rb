RSpec.describe Beds24::Bookings::Payments::Record do
  include_context 'operations'

  let(:args) { { booking_id: 81, attributes: } }
  let(:attributes) { { amount:, description: } }
  let(:amount) { BigDecimal('4379.62') }
  let(:description) { 'Stripe pi_3SFm2kAD4JnZ5KcB1qX9vT7L' }
  let(:saved) { { success: true, modified: { id: 81, invoiceItems: [{ id: 9 }] } } }

  context 'with valid arguments' do
    before do
      stub_beds24(:post, 'bookings', body: [saved])

      result
    end

    it_behaves_like 'successful call', value: -> { saved }

    it 'posts a payment line on the booking' do
      expect(a_beds24_request(:post, 'bookings', body: [{ id: 81, invoiceItems: [{ type: 'payment', amount: 4379.62, description: }] }])).to have_been_made.once
    end
  end

  context 'with a zero amount' do
    let(:amount) { 0 }
    let(:message) { 'amount: must_be_positive' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end

  context 'with a description past the wire limit' do
    let(:description) { 'a' * 251 }
    let(:message) { 'description: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
