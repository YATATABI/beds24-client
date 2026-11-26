RSpec.describe Beds24::AccessTokens::Show do
  include_context 'operations'

  let(:args) { {} }
  let(:details) do
    { validToken: true, token: { ownerId: 1, expiresIn: 86_000, scopes: ['read:bookings', 'write:bookings'], linkedProperties: false }, diagnostics: { requestIp: '203.0.113.7' } }
  end

  before { stub_beds24(:get, 'authentication/details', body: details) }

  it_behaves_like 'successful call', value: -> { details }
end
