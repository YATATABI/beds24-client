RSpec.describe Beds24::ApiError do
  subject(:error) { described_class.new(instance_double(Faraday::Response, status:, body:, headers:)) }

  let(:status) { 400 }
  let(:body) { { success: false, type: 'error', code: 400, error: 'Request body must be an array' } }
  let(:headers) { {} }

  it { is_expected.to have_attributes(status: 400, code: 400, message: 'Request body must be an array', retryable_non_delivery?: false, permanent_rejection?: true) }

  context 'when Beds24 answers 401' do
    let(:status) { 401 }
    let(:body) { { success: false, code: 401, error: 'Token is missing' } }

    it { is_expected.to have_attributes(message: 'Token is missing', retryable_non_delivery?: true, permanent_rejection?: false, transient?: true) }
  end

  context 'when the envelope carries a Beds24 code' do
    let(:body) { { success: false, type: 'error', code: 2002, error: 'Occupancy not defined' } }

    it { is_expected.to have_attributes(status: 400, code: 2002, permanent_rejection?: true) }
  end

  context 'when the credits are used up' do
    let(:status) { 429 }
    let(:body) { { success: false, code: 429, error: 'Usage limit exceeded in last 5 minutes' } }
    let(:headers) { { 'X-FiveMinCreditLimit-ResetsIn' => '95' } }

    it { is_expected.to have_attributes(throttled?: true, retry_after: 95, retryable_non_delivery?: true, permanent_rejection?: false) }

    context 'with another status' do
      let(:status) { 400 }

      it { is_expected.to have_attributes(throttled?: true, retryable_non_delivery?: true, permanent_rejection?: false) }
    end
  end

  context 'when Beds24 answers 500' do
    let(:status) { 500 }
    let(:body) { '' }

    it { is_expected.to have_attributes(message: '500', retryable_non_delivery?: false, permanent_rejection?: false, transient?: true) }
  end

  context 'when a write refuses its only item' do
    let(:status) { 201 }
    let(:body) { [{ success: false, errors: [{ action: 'new', field: 'roomId', message: 'Room not found' }, { field: 'arrival', message: 'Invalid date' }] }] }

    it { is_expected.to have_attributes(message: 'Room not found, Invalid date', refused_items?: true, partially_applied?: false, permanent_rejection?: true) }
  end

  context 'when a write saves the booking and refuses a part of it' do
    let(:status) { 201 }
    let(:body) { [{ success: false, new: { id: 81 }, errors: [{ field: 'infoItems', message: 'Invalid info item' }] }] }

    it { is_expected.to have_attributes(message: 'Invalid info item', refused_items?: true, partially_applied?: true, permanent_rejection?: false) }
  end
end
