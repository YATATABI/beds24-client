RSpec.describe Beds24::Rooms::Calendars::Show do
  include_context 'operations'

  let(:args) { { room_id: 70, start_date: Date.new(2026, 8, 1), end_date: } }
  let(:end_date) { Date.new(2026, 8, 7) }
  let(:calendar) do
    [
      { from: '2026-08-01', to: '2026-08-02', numAvail: 1, minStay: 2, maxStay: 30, override: 'none', price1: 900, price2: 800 },
      { from: '2026-08-03', to: '2026-08-04', numAvail: 0, minStay: 2, maxStay: 30, override: 'none', price1: 900, price2: 800 },
      { from: '2026-08-05', to: '2026-08-05', numAvail: 1, minStay: 2, maxStay: 30, override: 'noCheckIn', price1: 950, price2: 850 },
      { from: '2026-08-06', to: '2026-08-07', numAvail: 1, minStay: 2, maxStay: 30, override: 'blackout', price1: 950, price2: 850 }
    ]
  end
  let(:rooms) { [{ propertyId: 7, roomId: 70, calendar: }] }

  def day(date, price, units, **attributes)
    { date:, price:, min_nights: 2, max_nights: 30, units:, **attributes }
  end

  context 'with valid arguments' do
    before do
      stub_beds24(:get, 'inventory/rooms/calendar', body: beds24_list('calendar', rooms))

      result
    end

    it_behaves_like 'successful call', value: -> {
      {
        available: [
          day('2026-08-01', 900, 1, check_in: true, check_out: true),
          day('2026-08-02', 900, 1, check_in: true, check_out: true),
          day('2026-08-03', 900, 0, check_in: false, check_out: true),
          day('2026-08-05', 950, 1, check_in: false, check_out: false)
        ],
        unavailable: [
          day('2026-08-04', 900, 0, check_in: false, check_out: false, blocked_as: [:no_availability]),
          day('2026-08-06', 950, 1, check_in: false, check_out: false, blocked_as: [:blackout]),
          day('2026-08-07', 950, 1, check_in: false, check_out: false, blocked_as: [:blackout])
        ]
      }
    }

    it 'asks Beds24 to include the values, which it leaves out otherwise' do
      query = {
        'roomId' => '70', 'startDate' => '2026-08-01', 'endDate' => '2026-08-07',
        'includeNumAvail' => 'true', 'includeMinStay' => 'true', 'includeMaxStay' => 'true', 'includeOverride' => 'true', 'includePrices' => 'true'
      }

      expect(a_beds24_request(:get, 'inventory/rooms/calendar', query:)).to have_been_made.once
    end

    context 'with another price rule' do
      let(:args) { super().merge(price_rule: 2) }

      it_behaves_like 'successful call', value_containing: -> { hash_including(available: array_including(day('2026-08-01', 800, 1, check_in: true, check_out: true))) }
    end

    context 'with days that take no check-out' do
      let(:calendar) do
        [
          { from: '2026-08-01', to: '2026-08-01', numAvail: 1, minStay: 2, maxStay: 30, override: 'noCheckOut', price1: 900 },
          { from: '2026-08-02', to: '2026-08-02', numAvail: 1, minStay: 2, maxStay: 30, override: 'noCheckInOrCheckOut', price1: 900 },
          { from: '2026-08-03', to: '2026-08-03', numAvail: 0, minStay: 2, maxStay: 30, override: 'noCheckOut', price1: 900 }
        ]
      end

      it_behaves_like 'successful call', value: -> {
        {
          available: [
            day('2026-08-01', 900, 1, check_in: true, check_out: false),
            day('2026-08-02', 900, 1, check_in: false, check_out: false)
          ],
          unavailable: [day('2026-08-03', 900, 0, check_in: false, check_out: false, blocked_as: [:no_availability])]
        }
      }
    end

    context 'when price1 is missing or zero and price_rule is omitted' do
      let(:calendar) do
        [
          { from: '2026-08-01', to: '2026-08-01', numAvail: 1, minStay: 2, maxStay: 30, override: 'none', price2: 12_500, price4: 7129 },
          { from: '2026-08-02', to: '2026-08-02', numAvail: 1, minStay: 2, maxStay: 30, override: 'none', price4: 14_500 },
          { from: '2026-08-03', to: '2026-08-03', numAvail: 1, minStay: 2, maxStay: 30, override: 'none', price1: 0, price2: 12_500 },
          { from: '2026-08-04', to: '2026-08-04', numAvail: 1, minStay: 2, maxStay: 30, override: 'none' }
        ]
      end

      it_behaves_like 'successful call', value: -> {
        {
          available: [
            day('2026-08-01', 12_500, 1, check_in: true, check_out: true),
            day('2026-08-02', 14_500, 1, check_in: true, check_out: true),
            day('2026-08-03', 12_500, 1, check_in: true, check_out: true),
            day('2026-08-04', nil, 1, check_in: true, check_out: true)
          ],
          unavailable: []
        }
      }

      context 'when price_rule 1 is explicitly requested' do
        let(:args) { super().merge(price_rule: 1) }

        it_behaves_like 'successful call', value_containing: -> { hash_including(available: array_including(day('2026-08-01', nil, 1, check_in: true, check_out: true))) }
      end
    end

    context 'when the room has no prices' do
      let(:rooms) { [] }

      it_behaves_like 'successful call', value: { available: [], unavailable: [] }
    end
  end

  context 'when the end date is not after the start date' do
    let(:end_date) { Date.new(2026, 8, 1) }
    let(:message) { 'end_date: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end

  context 'when price_rule is invalid' do
    let(:args) { super().merge(price_rule: 0) }
    let(:message) { 'price_rule: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
