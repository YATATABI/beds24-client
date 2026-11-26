RSpec.describe Beds24::Webhooks::Sync do
  include_context 'operations'

  let(:args) { { url: } }
  let(:url) { 'https://core.example.com/webhooks/beds24' }
  let(:header) { 'X-Beds24-Webhook-Key: test-webhook-key' }
  let(:index) { operation_stub(Beds24::Webhooks::Index) }
  let(:update) { operation_stub(Beds24::Webhooks::Update) }
  let(:existing) do
    [
      { property_id: 7 },
      { property_id: 8, url: 'https://old.example.com/webhooks', version: 'twoWithPersonalData', customHeader: header },
      { property_id: 9, url: "#{url} ", version: 'twoWithPersonalData', customHeader: header },
      { property_id: 10, url:, version: 'twoWithPersonalData', customHeader: 'X-Beds24-Webhook-Key: rotated-out' }
    ]
  end

  before do
    allow(index).to receive(:call).and_return(Success(existing))
    allow(update).to receive(:call).and_return(Success({ success: true }))

    result
  end

  it_behaves_like 'successful call', value: { created: [7], updated: [8, 10], unchanged: [9] }

  it 'calls Beds24::Webhooks::Update for the properties whose webhook is missing or drifted' do
    [7, 8, 10].each { |property_id| expect(update).to have_received(:call).with(property_id:, url:, version: 'twoWithPersonalData') }
    expect(update).not_to have_received(:call).with(hash_including(property_id: 9))
  end

  context 'without a url' do
    let(:url) { nil }
    let(:message) { 'url: required' }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
