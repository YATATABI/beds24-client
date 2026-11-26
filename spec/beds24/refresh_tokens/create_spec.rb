RSpec.describe Beds24::RefreshTokens::Create do
  include_context 'operations'

  let(:args) { { invite_code:, device_name: 'core' } }
  let(:invite_code) { 'invite-code' }
  let(:setup_stub) { stub_request(:get, beds24_url('authentication/setup')) }

  context 'with a valid invite code' do
    before { setup_stub.to_return(status: 200, body: { token: 'access', expiresIn: 86_400, refreshToken: 'refresh' }.to_json, headers: Beds24Stubs::JSON_HEADERS) }

    it_behaves_like 'successful call', value: { refreshToken: 'refresh', token: 'access', expiresIn: 86_400 }

    it 'sends the code and device name as headers, without a token' do
      result

      expect(setup_stub.with(headers: { 'code' => 'invite-code', 'deviceName' => 'core' }) { |request| !request.headers.key?('Token') }).to have_been_requested.once
    end
  end

  context 'when Beds24 refuses the code' do
    let(:message) { 'Token not valid' }

    before { setup_stub.to_return(status: 401, body: { success: false, type: 'error', code: 401, error: message }.to_json, headers: Beds24Stubs::JSON_HEADERS) }

    it_behaves_like 'failed call', failure_class: Beds24::ApiError
  end

  context 'without an invite code' do
    let(:invite_code) { '' }
    let(:message) { 'invite_code: required' }
    let(:fatal) { true }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
