RSpec.describe Beds24::Bookings::Status::Cancel do
  include_context 'operations'

  let(:args) { { booking_id: 81 } }
  let(:update) { operation_stub(Beds24::Bookings::Status::Update) }

  before do
    allow(update).to receive(:call).and_return(update_result)

    result
  end

  context 'when Beds24 takes the status' do
    let(:update_result) { Success(true) }

    it_behaves_like 'successful call', value: true

    it 'calls Beds24::Bookings::Status::Update with cancelled' do
      expect(update).to have_received(:call).with(booking_id: 81, status: 'cancelled')
    end
  end

  context 'when the update fails' do
    let(:update_result) { Failure(Beds24::Error.new('Booking not found')) }
    let(:message) { 'Booking not found' }

    it_behaves_like 'failed call', failure_class: Beds24::Error
  end
end
