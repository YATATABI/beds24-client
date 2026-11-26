RSpec.describe Beds24::Bookings::Search do
  include_context 'operations'

  let(:args) { { attributes: } }
  let(:body) { beds24_list('booking', [{ id: 81, status: 'confirmed', arrival: '2026-07-01', departure: '2026-07-02' }], next_page: true) }

  def query
    request = nil
    expect(a_beds24_request(:get, 'bookings').with { |made| request = made }).to have_been_made.once

    beds24_query(request)
  end

  context 'with valid arguments' do
    before do
      stub_beds24(:get, 'bookings', body:)

      result
    end

    context 'with identifier filters' do
      let(:attributes) { { status: %w[confirmed new], room_id: [70, 71], channel: 'airbnb', search: 'Apple' } }

      it_behaves_like 'successful call', value: -> { body.slice(:data, :count, :pages) }

      it 'sends lists as repeated keys' do
        expect(query).to eq('status' => %w[confirmed new], 'roomId' => %w[70 71], 'channel' => 'airbnb', 'searchString' => 'Apple')
      end
    end

    context 'with an exact arrival and an open departure range' do
      let(:attributes) { { arrival: Date.new(2026, 7, 1), departure: Date.new(2026, 7, 2).. } }

      it 'maps the date onto the exact filter and the range onto From' do
        expect(query).to eq('arrival' => '2026-07-01', 'departureFrom' => '2026-07-02')
      end
    end

    context 'with a modified_at range, includes and a page' do
      let(:args) { { attributes:, include: [:info_items], page: 2 } }
      let(:attributes) { { modified_at: Time.new(2026, 1, 1, 9, 0, 0, '+09:00')..Time.utc(2026, 1, 2) } }

      it 'sends the bounds in UTC without an offset' do
        expect(query).to eq('modifiedFrom' => '2026-01-01T00:00:00', 'modifiedTo' => '2026-01-02T00:00:00', 'includeInfoItems' => 'true', 'page' => '2')
      end
    end
  end

  context 'with invalid arguments' do
    context 'when no attributes are given' do
      let(:attributes) { {} }
      let(:message) { 'attributes: required' }

      it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
    end

    context 'when a filter is unknown' do
      let(:attributes) { { guest_id: 1 } }
      let(:message) { 'attributes: invalid' }

      it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
    end

    context 'when a status is unknown' do
      let(:attributes) { { status: 'canceled' } }
      let(:message) { 'status: invalid' }

      it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
    end

    context 'when a time filter is not a range' do
      let(:attributes) { { booked_at: Time.utc(2026, 1, 1) } }
      let(:message) { 'booked_at: invalid' }

      it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
    end

    context 'when an identifier filter takes a range' do
      let(:attributes) { { room_id: 1..2 } }
      let(:message) { 'room_id: invalid' }

      it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
    end
  end
end
