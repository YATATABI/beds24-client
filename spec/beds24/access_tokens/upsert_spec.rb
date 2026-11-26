RSpec.describe Beds24::AccessTokens::Upsert do
  subject(:result) { described_class.new.call }

  let(:store) { Beds24.config.token_store }
  let(:mint_stub) { stub_request(:get, beds24_url('authentication/token')) }
  let(:minted) { { status: 200, body: { token: 'minted-token', expiresIn: 86_400 }.to_json, headers: Beds24Stubs::JSON_HEADERS } }

  context 'when an active token is stored' do
    it 'returns it without a request' do
      expect(result.value!.access_token).to eq('test-access-token')
      expect(mint_stub).not_to have_been_requested
    end

    context 'with force: true' do
      subject(:result) { described_class.new.call(force: true) }

      before { mint_stub.to_return(minted) }

      it 'mints a token all the same' do
        expect(result.value!.access_token).to eq('minted-token')
      end
    end
  end

  context 'when the stored token is expired' do
    before do
      freeze_time
      store.save(slot_key: 'default_0', access_token: 'expired-token', expires_at: Time.now - 3600)
      mint_stub.to_return(minted)
    end

    it 'mints a token with the refresh token and stores it for the life Beds24 gave it' do
      expect(result.value!.access_token).to eq('minted-token')
      expect(store.read('default_0')).to have_attributes(access_token: 'minted-token', expires_at: Time.now + 86_400)
      expect(mint_stub.with(headers: { 'refreshToken' => 'test-default-0-refresh-token' })).to have_been_requested.once
    end
  end

  context 'when the stored token expires within the refresh window' do
    before do
      store.save(slot_key: 'default_0', access_token: 'aging-token', expires_at: Time.now + 300)
      mint_stub.to_return(status: 500, body: '')
    end

    it 'keeps the stored token when the mint fails' do
      expect(result.value!.access_token).to eq('aging-token')
      expect(mint_stub).to have_been_requested.once
    end
  end

  context 'when no token is stored and the mint fails' do
    before do
      Beds24.config.token_store = Beds24::MemoryTokenStore.new
      mint_stub.to_return(status: 401, body: { success: false, type: 'error', code: 401, error: 'Token not valid' }.to_json, headers: Beds24Stubs::JSON_HEADERS)
    end

    it 'raises, and a second call within the interval is throttled without a request' do
      expect { described_class.new.call! }.to raise_error(Beds24::ApiError, 'Token not valid')
      expect { described_class.new.call! }.to raise_error(Beds24::ThrottledError)
      expect(mint_stub).to have_been_requested.once
    end
  end

  context 'with a long life token' do
    before { Beds24.configure { |beds24| beds24.credentials = { default: { token: 'long-life-token' } } } }

    it 'returns it without a request' do
      expect(result.value!.access_token).to eq('long-life-token')
      expect(mint_stub).not_to have_been_requested
    end
  end

  context 'without credentials for the slot' do
    before do
      Beds24.configure do |beds24|
        beds24.credentials = { default: {} }
        beds24.token_store = Beds24::MemoryTokenStore.new
      end
    end

    it 'fails before any request' do
      expect(result.failure).to be_a(Beds24::Error).and have_attributes(message: 'Beds24 refresh token is not configured for default', fatal: true)
    end
  end
end
