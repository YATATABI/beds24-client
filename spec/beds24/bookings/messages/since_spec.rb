RSpec.describe Beds24::Bookings::Messages::Since do
  include_context 'operations'

  let(:args) { { booking_id: 81, since: } }
  let(:since) { nil }
  let(:index) { operation_stub(Beds24::Bookings::Messages::Index) }
  let(:newer) { { id: 502, booking_id: 81, source: 'guest', body: 'And the wifi?', sent_at: Time.utc(2026, 1, 3, 10) } }
  let(:older) { { id: 501, booking_id: 81, source: 'guest', body: 'What is the door code?', sent_at: Time.utc(2026, 1, 2, 10) } }

  before do
    travel_to Time.utc(2026, 1, 3, 12)
    allow(index).to receive(:call).and_return(*pages)
  end

  def page(messages, next_page: nil)
    Success({ results: messages, next_page: })
  end

  context 'when the first page is the last' do
    let(:pages) { [page([older, newer])] }

    it_behaves_like 'successful call', value: -> { [older, newer] }
  end

  context 'when Beds24 has another page' do
    let(:pages) { [page([older], next_page: 2), page([newer])] }

    before { result }

    it_behaves_like 'successful call', value: -> { [older, newer] }

    it 'calls Beds24::Bookings::Messages::Index with the next page' do
      expect(index).to have_received(:call).with(booking_id: 81, max_age: nil, page: 2)
    end
  end

  context 'with since' do
    let(:since) { Time.utc(2026, 1, 2, 12) }
    let(:pages) { [page([older, newer])] }

    before { result }

    it_behaves_like 'successful call', value: -> { [newer] }

    it 'asks Beds24 for the whole days that reach back to it' do
      expect(index).to have_received(:call).with(booking_id: 81, max_age: 1, page: nil)
    end
  end

  context 'when the pages exceed MAX_PAGES' do
    let(:pages) { [page([older], next_page: 2), page([newer], next_page: 3)] }
    let(:message) { 'Beds24 messages pagination exceeded 2 pages' }
    let(:fatal) { true }

    before { stub_const("#{described_class}::MAX_PAGES", 2) }

    it_behaves_like 'failed call', failure_class: Beds24::Error
  end

  context 'without a booking and without since' do
    let(:args) { {} }
    let(:pages) { [page([])] }
    let(:message) { 'since: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
