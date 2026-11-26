RSpec.describe Beds24::Bookings::Show do
  include_context 'operations'

  let(:args) { { booking_id: } }
  let(:booking_id) { 81 }
  let(:booking) { { id: 81, propertyId: 7, roomId: 70, status: 'confirmed', arrival: '2026-06-01', departure: '2026-06-04', firstName: 'Tim', lastName: 'Apple' } }
  let(:found) { [booking] }

  before { stub_beds24(:get, 'bookings', body: beds24_list('booking', found)) }

  it_behaves_like 'successful call', value: -> { booking }

  context 'when the booking does not exist' do
    let(:found) { [] }
    let(:message) { 'Booking 81 not found on Beds24' }
    let(:fatal) { true }

    it_behaves_like 'failed call', failure_class: Beds24::Error
  end

  context 'without a booking id' do
    let(:booking_id) { nil }
    let(:message) { 'booking_id: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
