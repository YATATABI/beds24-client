RSpec.describe Beds24::Properties::Index do
  include_context 'operations'

  let(:args) { { property_ids: [7], include: %i[all_rooms unit_details], texts: ['roomType'], languages: %w[en ja] } }
  let(:body) { beds24_list('property', [{ id: 7, name: 'Kyoto Machiya', currency: 'JPY', roomTypes: [{ id: 70, name: 'Whole house', qty: 1, units: [{ id: 1, name: '1' }] }] }]) }

  context 'with valid arguments' do
    before do
      stub_beds24(:get, 'properties', body:)

      result
    end

    it_behaves_like 'successful call', value: -> { body.slice(:data, :count, :pages) }

    it 'asks for the included parts' do
      query = { 'id' => '7', 'includeAllRooms' => 'true', 'includeUnitDetails' => 'true', 'includeTexts' => 'roomType', 'includeLanguages' => %w[en ja] }

      expect(a_beds24_request(:get, 'properties', query:)).to have_been_made.once
    end
  end

  context 'with an unknown include' do
    let(:args) { { include: [:calendar] } }
    let(:message) { 'include: invalid' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
