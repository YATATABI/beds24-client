RSpec.describe 'Beds24 properties API' do
  describe 'Properties::Index', vcr: { cassette_name: 'properties/index' } do
    it 'returns the property with rooms, webhooks and credit headers' do
      result = Beds24::Properties::Index.new.call(
        property_ids: [370_921],
        include: %i[all_rooms unit_details offers price_rules],
        texts: ['all'],
        languages: ['all']
      )

      expect(result).to be_success_monad
      expect(result.value!).to include(count: 1, pages: hash_including(nextPageExists: false))

      property = result.value!.fetch(:data).first
      expect(property).to include(
        id: 370_921,
        name: 'Sample home01',
        currency: 'JPY',
        webhooks: hash_including(version: 'one', url: '', customHeader: ''),
        roomTypes: [hash_including(id: 763_747, propertyId: 370_921, qty: 1)]
      )
      expect(Beds24.last_credits).to include(remaining: a_kind_of(Float), resets_in: a_kind_of(Integer), cost: a_kind_of(Float))
    end
  end
end
