RSpec.describe 'Beds24 token APIs' do
  describe 'AccessTokens::Upsert', vcr: { cassette_name: 'access_tokens/upsert' } do
    it 'mints an access token from the refresh token' do
      freeze_time do
        Beds24.config.token_store = Beds24::MemoryTokenStore.new

        result = Beds24::AccessTokens::Upsert.new.call

        expect(result).to be_success_monad
        expect(result.value!).to have_attributes(access_token: '[BEDS24_TOKEN]', expires_at: Time.now + 86_400)
      end
    end
  end

  describe 'AccessTokens::Show', vcr: { cassette_name: 'access_tokens/show' } do
    it 'returns the token scopes, expiry and owner details' do
      result = Beds24::AccessTokens::Show.new.call

      expect(result).to be_success_monad
      expect(result.value!).to include(
        validToken: true,
        token: hash_including(
          ownerId: 178_780,
          onlyPropertyId: 370_921,
          scopes: include('read:bookings', 'write:bookings', 'read:properties', 'write:properties')
        )
      )
      expect(Beds24.last_credits).to eq(remaining: nil, resets_in: nil, cost: nil)
    end
  end

  describe 'RefreshTokens::Create', vcr: { cassette_name: 'refresh_tokens/create_invalid' } do
    it 'fails with ApiError when the invite code is invalid' do
      result = Beds24::RefreshTokens::Create.new.call(invite_code: 'invalid-invite-code', device_name: 'beds24-client')

      expect(result).to be_failure
      expect(result.failure).to be_a(Beds24::ApiError).and have_attributes(status: 401, code: 401, message: 'Token not valid')
    end
  end
end
