RSpec.describe Beds24::Webhooks::Update do
  include_context 'operations'

  let(:args) { { property_id: 7, url: } }
  let(:url) { 'https://core.example.com/webhooks/beds24' }
  let(:saved) { { success: true, modified: { id: 7 } } }

  context 'with valid arguments' do
    before do
      stub_beds24(:post, 'properties', body: [saved])

      result
    end

    it_behaves_like 'successful call', value: -> { saved }

    it 'sets the webhook with the key header on the property' do
      webhooks = { url:, version: 'twoWithPersonalData', customHeader: 'X-Beds24-Webhook-Key: test-webhook-key' }

      expect(a_beds24_request(:post, 'properties', body: [{ id: 7, webhooks: }])).to have_been_made.once
    end
  end

  context 'without a webhook key' do
    before do
      Beds24.configure { |beds24| beds24.credentials = BEDS24_TEST_CREDENTIALS.except(:webhook_key) }
      stub_beds24(:post, 'properties', body: [saved])

      result
    end

    it 'leaves the custom header alone' do
      expect(a_beds24_request(:post, 'properties', body: [{ id: 7, webhooks: { url:, version: 'twoWithPersonalData' } }])).to have_been_made.once
    end
  end

  context 'without a url' do
    let(:url) { '' }
    let(:message) { 'url: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end

  context 'with an unknown version' do
    let(:args) { { property_id: 7, url:, version: 'three' } }
    let(:message) { 'version: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
