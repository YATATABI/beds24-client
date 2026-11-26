RSpec.describe Beds24::Webhooks::Index do
  include_context 'operations'

  let(:args) { { property_ids: [7, 8] } }

  let(:first_page) { beds24_list('property', [{ id: 7, name: 'Kyoto', webhooks: { url: 'https://core.example.com/webhooks/beds24', version: 'twoWithPersonalData' } }], next_page: true) }
  let(:last_page) { beds24_list('property', [{ id: 8, name: 'Osaka' }]) }

  before do
    stub_request(:get, beds24_pattern('properties')).to_return(
      { status: 200, body: first_page.to_json, headers: Beds24Stubs::JSON_HEADERS },
      { status: 200, body: last_page.to_json, headers: Beds24Stubs::JSON_HEADERS }
    )

    result
  end

  it_behaves_like 'successful call', value: [
    { property_id: 7, url: 'https://core.example.com/webhooks/beds24', version: 'twoWithPersonalData' },
    { property_id: 8 }
  ]

  it 'reads every page of the properties' do
    expect(a_beds24_request(:get, 'properties', query: { 'id' => %w[7 8] })).to have_been_made.once
    expect(a_beds24_request(:get, 'properties', query: { 'id' => %w[7 8], 'page' => '2' })).to have_been_made.once
  end
end
