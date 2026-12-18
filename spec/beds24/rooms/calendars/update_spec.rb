RSpec.describe Beds24::Rooms::Calendars::Update do
  include_context 'operations'

  let(:args) { { room_id: 70, from: Date.new(2026, 8, 3), to:, override: 'blackout' } }
  let(:to) { Date.new(2026, 8, 5) }
  let(:saved) { { success: true, modified: { roomId: 70 } } }

  context 'with valid arguments' do
    before do
      stub_beds24(:post, 'inventory/rooms/calendar', body: [saved])

      result
    end

    it_behaves_like 'successful call', value: -> { saved }

    it 'posts the override for the nights under the room' do
      body = [{ roomId: 70, calendar: [{ from: '2026-08-03', to: '2026-08-05', override: 'blackout' }] }]

      expect(a_beds24_request(:post, 'inventory/rooms/calendar', body:)).to have_been_made.once
    end
  end

  context 'when Beds24 refuses the nights' do
    before { stub_beds24(:post, 'inventory/rooms/calendar', body: [{ success: false, errors: [{ field: 'roomId', message: 'invalid' }] }]) }

    it_behaves_like 'failed call', failure_class: Beds24::ApiError
  end

  context 'with a last night before the first' do
    let(:to) { Date.new(2026, 8, 2) }
    let(:message) { 'to: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end

  context 'with an unknown override' do
    let(:args) { super().merge(override: 'closed') }
    let(:message) { 'override: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
