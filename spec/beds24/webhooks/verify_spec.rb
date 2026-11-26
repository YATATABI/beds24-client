RSpec.describe Beds24::Webhooks::Verify do
  include_context 'operations'

  let(:args) { { headers: } }
  let(:headers) { { 'X-Beds24-Webhook-Key' => 'test-webhook-key' } }

  it_behaves_like 'successful call', value: true

  context 'with Rack headers' do
    let(:headers) { { 'HTTP_X_BEDS24_WEBHOOK_KEY' => 'test-webhook-key' } }

    it_behaves_like 'successful call', value: true
  end

  context 'without the header' do
    let(:headers) { {} }
    let(:message) { 'Missing Beds24 webhook key header' }

    it_behaves_like 'failed call', failure_class: Beds24::Error
  end

  context 'when the key does not match' do
    let(:headers) { { 'X-Beds24-Webhook-Key' => 'another-key' } }
    let(:message) { 'Beds24 webhook key does not match' }

    it_behaves_like 'failed call', failure_class: Beds24::Error
  end

  context 'when the webhook key is not configured' do
    let(:message) { 'Beds24 webhook key is not configured' }

    before { Beds24.configure { |beds24| beds24.credentials = BEDS24_TEST_CREDENTIALS.except(:webhook_key) } }

    it_behaves_like 'failed call', failure_class: Beds24::Error
  end
end
