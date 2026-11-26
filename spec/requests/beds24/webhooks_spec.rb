RSpec.describe 'Beds24 webhooks APIs' do
  let(:property_id) { 370_921 }

  describe 'Webhooks::Index', vcr: { cassette_name: 'webhooks/index' } do
    it 'reads the webhook configuration from GET /properties' do
      result = Beds24::Webhooks::Index.new.call(property_ids: [property_id])

      expect(result).to be_success_monad
      expect(result.value!).to eq([{ property_id:, version: 'one', url: '', additionalData: 'none', customHeader: '' }])
    end
  end

  describe 'Webhooks::Sync' do
    it 'creates the webhook when none is configured', vcr: { cassette_name: 'webhooks/sync_created' } do
      result = Beds24::Webhooks::Sync.new.call(url: 'https://example.com/webhooks/beds24', property_ids: [property_id])

      expect(result).to be_success_monad
      expect(result.value!).to eq(created: [property_id])
      expect(Beds24.last_credits).to eq(remaining: 64.2, resets_in: 133, cost: 1.0)
    end

    it 'reports unchanged when the webhook already matches', vcr: { cassette_name: 'webhooks/sync_unchanged' } do
      result = Beds24::Webhooks::Sync.new.call(url: 'https://example.com/webhooks/beds24', property_ids: [property_id])

      expect(result).to be_success_monad
      expect(result.value!).to eq(unchanged: [property_id])
    end

    it 'updates the webhook when the URL changes', vcr: { cassette_name: 'webhooks/sync_updated' } do
      result = Beds24::Webhooks::Sync.new.call(url: 'https://example.com/webhooks/beds24-v2', property_ids: [property_id])

      expect(result).to be_success_monad
      expect(result.value!).to eq(updated: [property_id])
    end
  end

  describe 'Webhooks::Update', vcr: { cassette_name: 'webhooks/update' } do
    it 'writes the webhook settings via POST /properties' do
      result = Beds24::Webhooks::Update.new.call(property_id:, url: 'https://example.com/webhooks/beds24')

      expect(result).to be_success_monad
      expect(result.value!).to eq(success: true, modified: { webhooks: { url: 'https://example.com/webhooks/beds24' } })
    end
  end
end
