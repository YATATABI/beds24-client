RSpec.describe Beds24::Bookings::Index do
  include_context 'operations'

  let(:args) { { booking_ids:, include: %i[invoice_items guests] } }
  let(:booking_ids) { [81, 82] }
  let(:bookings) { [{ id: 81, status: 'confirmed' }, { id: 82, status: 'cancelled' }] }

  context 'with valid arguments' do
    before do
      stub_beds24(:get, 'bookings', body: beds24_list('booking', bookings))

      result
    end

    it_behaves_like 'successful call', value: -> { bookings }

    it 'asks for the ids in every status, with the included parts' do
      query = { 'id' => %w[81 82], 'status' => Beds24::Bookings::STATUSES.sort, 'includeInvoiceItems' => 'true', 'includeGuests' => 'true' }

      expect(a_beds24_request(:get, 'bookings', query:)).to have_been_made.once
    end
  end

  context 'with more ids than a page holds' do
    let(:booking_ids) { (1..101).to_a }
    let(:message) { 'booking_ids: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end

  context 'with an unknown include' do
    let(:args) { { booking_ids:, include: [:money] } }
    let(:message) { 'include: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
