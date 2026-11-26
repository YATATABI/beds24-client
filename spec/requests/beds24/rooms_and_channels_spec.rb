RSpec.describe 'Beds24 rooms and channels APIs' do
  let(:property_id) { 370_921 }
  let(:room_id) { 763_747 }

  describe 'Rooms::Calendars::Show', vcr: { cassette_name: 'rooms/calendars_show_missing_scope' } do
    it 'fails with 401 Token not valid when the token lacks read:inventory' do
      result = Beds24::Rooms::Calendars::Show.new.call(room_id:, start_date: Date.new(2027, 7, 1), end_date: Date.new(2027, 7, 7))

      expect(result).to be_failure
      expect(result.failure).to be_a(Beds24::ApiError).and have_attributes(status: 401, code: 401, message: 'Token not valid', retryable_non_delivery?: true)
    end
  end

  describe 'Channels::Airbnb::Reviews::Index', vcr: { cassette_name: 'channels/airbnb_reviews_index' } do
    it 'returns an empty list for an unlinked room' do
      result = Beds24::Channels::Airbnb::Reviews::Index.new.call(room_id:)

      expect(result).to be_success_monad
      expect(result.value!).to eq([])
      expect(Beds24.last_credits).to eq(remaining: 68.2, resets_in: 137, cost: 1.0)
    end
  end

  describe 'Channels::BookingCom::Reviews::Index', vcr: { cassette_name: 'channels/booking_com_reviews_index' } do
    it 'returns an empty list for an unlinked property' do
      result = Beds24::Channels::BookingCom::Reviews::Index.new.call(property_id:, since: Date.new(2026, 11, 1))

      expect(result).to be_success_monad
      expect(result.value!).to eq([])
      expect(Beds24.last_credits).to eq(remaining: 67.2, resets_in: 136, cost: 1.0)
    end
  end
end
