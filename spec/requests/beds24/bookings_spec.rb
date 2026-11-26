RSpec.describe 'Beds24 bookings APIs' do
  let(:property_id) { 370_921 }
  let(:room_id) { 763_747 }
  let(:future_booking_id) { 96_791_524 }
  let(:past_booking_id) { 96_791_525 }

  describe 'Bookings::Create' do
    it 'creates a future booking and records credits', vcr: { cassette_name: 'bookings/create' } do
      result = Beds24::Bookings::Create.new.call(
        attributes: {
          roomId: room_id, status: 'confirmed', arrival: '2027-07-10', departure: '2027-07-13',
          numAdult: 2, numChild: 0, firstName: 'Jane', lastName: 'Doe', email: 'jane.doe@example.com',
          price: 30_000, custom1: 'vcr-future-booking'
        }
      )

      expect(result).to be_success_monad
      expect(result.value!).to include(
        success: true,
        new: hash_including(id: future_booking_id, firstName: 'Jane', lastName: 'Doe', price: 30_000, custom1: 'vcr-future-booking')
      )
      expect(Beds24.last_credits).to eq(remaining: 94.9, resets_in: 165, cost: 1.1)
    end

    it 'creates a past booking', vcr: { cassette_name: 'bookings/create_past' } do
      result = Beds24::Bookings::Create.new.call(
        attributes: {
          roomId: room_id, status: 'confirmed', arrival: '2026-02-10', departure: '2026-02-12',
          numAdult: 1, firstName: 'John', lastName: 'Past', price: 15_000, custom1: 'vcr-past-booking'
        }
      )

      expect(result).to be_success_monad
      expect(result.value!).to include(success: true, new: hash_including(id: past_booking_id, custom1: 'vcr-past-booking'))
    end

    it 'fails cleanly when Beds24 refuses the item inside a 201', vcr: { cassette_name: 'bookings/create_refused' } do
      result = Beds24::Bookings::Create.new.call(attributes: { roomId: 999_999_999, arrival: '2027-08-01', departure: '2027-08-02' })

      expect(result).to be_failure
      expect(result.failure).to be_a(Beds24::ApiError).and have_attributes(
        status: 201, message: 'invalid', refused_items?: true, partially_applied?: false, permanent_rejection?: true
      )
      expect(Beds24.unapplied?(result.failure)).to be(true)
    end
  end

  describe 'Bookings::Show' do
    it 'reads a booking with includes', vcr: { cassette_name: 'bookings/show' } do
      result = Beds24::Bookings::Show.new.call(booking_id: future_booking_id, include: %i[info_items guests booking_group])

      expect(result).to be_success_monad
      expect(result.value!).to include(
        id: future_booking_id, propertyId: property_id, roomId: room_id, status: 'confirmed',
        arrival: '2027-07-10', departure: '2027-07-13', firstName: 'Jane', lastName: 'Doe', infoItems: [], guests: []
      )
    end

    it 'returns a past booking by id without a date filter', vcr: { cassette_name: 'bookings/show_past' } do
      result = Beds24::Bookings::Show.new.call(booking_id: past_booking_id)

      expect(result).to be_success_monad
      expect(result.value!).to include(id: past_booking_id, arrival: '2026-02-10', departure: '2026-02-12', firstName: 'John')
    end
  end

  describe 'Bookings::Index', vcr: { cassette_name: 'bookings/index' } do
    it 'fetches multiple bookings via repeated id query keys including past ones' do
      result = Beds24::Bookings::Index.new.call(booking_ids: [future_booking_id, past_booking_id], include: %i[info_items guests])

      expect(result).to be_success_monad
      expect(result.value!.pluck(:id)).to contain_exactly(future_booking_id, past_booking_id)
    end
  end

  describe 'Bookings::Search' do
    it 'treats arrivalFrom and arrivalTo as inclusive', vcr: { cassette_name: 'bookings/search_by_arrival' } do
      result = Beds24::Bookings::Search.new.call(attributes: { property_id:, arrival: Date.new(2027, 7, 10)..Date.new(2027, 7, 10) })

      expect(result).to be_success_monad
      expect(result.value!).to include(count: 1, data: [hash_including(id: future_booking_id, arrival: '2027-07-10')])
    end

    it 'filters modified_at in UTC and matches past bookings too', vcr: { cassette_name: 'bookings/search_by_modified_at' } do
      window = Time.utc(2026, 11, 26, 11, 40, 54)..Time.utc(2026, 11, 26, 11, 44, 58)
      result = Beds24::Bookings::Search.new.call(attributes: { property_id:, modified_at: window })

      expect(result).to be_success_monad
      expect(result.value!.fetch(:data).pluck(:id)).to contain_exactly(future_booking_id, past_booking_id)
      expect(Beds24.last_credits).to eq(remaining: 87.2, resets_in: 157, cost: 1.0)
    end

    it 'filters by channel, searchString and repeated status values', vcr: { cassette_name: 'bookings/search_by_filters' } do
      result = Beds24::Bookings::Search.new.call(attributes: { property_id:, channel: 'direct', search: 'Jane', status: %w[confirmed new] })

      expect(result).to be_success_monad
      expect(result.value!).to include(count: 1, data: [hash_including(id: future_booking_id, channel: 'direct', firstName: 'Jane')])
    end
  end

  describe 'Bookings::Recover', vcr: { cassette_name: 'bookings/recover' } do
    it 'finds the booking by room, dates and custom1' do
      result = Beds24::Bookings::Recover.new.call(
        room_id:, arrival: Date.new(2027, 7, 10), departure: Date.new(2027, 7, 13), attributes: { custom1: 'vcr-future-booking' }
      )

      expect(result).to be_success_monad
      expect(result.value!).to eq(future_booking_id)
    end
  end

  describe 'Bookings::Update', vcr: { cassette_name: 'bookings/update' } do
    it 'updates fields and adds info items' do
      result = Beds24::Bookings::Update.new.call(
        booking_id: future_booking_id,
        attributes: { notes: 'Updated via VCR recording', infoItems: [{ code: 'DOOR', text: '1234' }] }
      )

      expect(result).to be_success_monad
      expect(result.value!).to include(
        success: true,
        modified: { notes: 'Updated via VCR recording' },
        new: { infoItems: [hash_including(bookingId: future_booking_id, code: 'DOOR', text: '1234')] }
      )
    end
  end

  describe 'Bookings::Dates::Update', vcr: { cassette_name: 'bookings/dates_update' } do
    it 'updates arrival, departure and arrival time' do
      result = Beds24::Bookings::Dates::Update.new.call(
        booking_id: future_booking_id, arrival: Date.new(2027, 7, 11), departure: Date.new(2027, 7, 14), arrival_time: '16:30'
      )

      expect(result).to be_success_monad
      expect(result.value!).to be(true)
    end
  end

  describe 'Bookings::Guests::Update', vcr: { cassette_name: 'bookings/guests_update' } do
    it 'updates adult and child counts' do
      result = Beds24::Bookings::Guests::Update.new.call(booking_id: future_booking_id, adults: 1, children: 1)

      expect(result).to be_success_monad
      expect(result.value!).to be(true)
    end
  end

  describe 'Bookings::Price::Update', vcr: { cassette_name: 'bookings/price_update' } do
    it 'updates the booking price' do
      result = Beds24::Bookings::Price::Update.new.call(booking_id: future_booking_id, amount: 35_000)

      expect(result).to be_success_monad
      expect(result.value!).to be(true)
    end
  end

  describe 'Bookings::CustomFields::Update', vcr: { cassette_name: 'bookings/custom_fields_update' } do
    it 'updates custom fields' do
      result = Beds24::Bookings::CustomFields::Update.new.call(booking_id: future_booking_id, custom_fields: { custom1: 'vcr-updated', custom2: 'extra' })

      expect(result).to be_success_monad
      expect(result.value!).to be(true)
    end
  end

  describe 'Bookings::Relocate', vcr: { cassette_name: 'bookings/relocate' } do
    it 'assigns room and unit' do
      result = Beds24::Bookings::Relocate.new.call(booking_id: future_booking_id, room_id:, unit_id: 1)

      expect(result).to be_success_monad
      expect(result.value!).to be(true)
    end
  end

  describe 'Bookings::Status::Update', vcr: { cassette_name: 'bookings/status_update' } do
    it 'changes the booking status' do
      result = Beds24::Bookings::Status::Update.new.call(booking_id: future_booking_id, status: 'request')

      expect(result).to be_success_monad
      expect(result.value!).to be(true)
    end
  end

  describe 'Bookings::Status::Cancel', vcr: { cassette_name: 'bookings/status_cancel' } do
    it 'cancels the booking' do
      result = Beds24::Bookings::Status::Cancel.new.call(booking_id: future_booking_id)

      expect(result).to be_success_monad
      expect(result.value!).to be(true)
    end
  end

  describe 'Bookings::Payments::Record', vcr: { cassette_name: 'bookings/payments_record' } do
    it 'adds a payment invoice item' do
      result = Beds24::Bookings::Payments::Record.new.call(booking_id: future_booking_id, attributes: { amount: 5000, description: 'Deposit payment' })

      expect(result).to be_success_monad
      expect(result.value!).to include(
        success: true,
        new: { invoiceItems: [hash_including(type: 'payment', amount: 5000, lineTotal: -5000, description: 'Deposit payment')] }
      )
    end
  end

  describe 'Bookings::InvoiceItems::Index', vcr: { cassette_name: 'bookings/invoice_items_missing_scope' } do
    it 'fails when the token lacks read:bookings-financial and Beds24 omits invoiceItems' do
      result = Beds24::Bookings::InvoiceItems::Index.new.call(booking_id: future_booking_id)

      expect(result).to be_failure
      expect(result.failure).to be_a(Beds24::Error).and have_attributes(message: 'Beds24 invoice items response has an unexpected shape.')
    end
  end

  describe 'Bookings::Payments::Index', vcr: { cassette_name: 'bookings/payments_index_missing_scope' } do
    it 'fails when the token lacks read:bookings-financial' do
      result = Beds24::Bookings::Payments::Index.new.call(booking_id: future_booking_id)

      expect(result).to be_failure
      expect(result.failure).to be_a(Beds24::Error).and have_attributes(message: 'Beds24 invoice items response has an unexpected shape.')
    end
  end
end
