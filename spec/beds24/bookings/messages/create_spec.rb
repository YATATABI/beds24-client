RSpec.describe Beds24::Bookings::Messages::Create do
  include_context 'operations'

  let(:args) { { booking_id: 81, body:, attachment: } }
  let(:body) { 'I need to check the availability.' }
  let(:attachment) { nil }
  let(:saved) { { success: true, new: { id: 503 } } }

  context 'with valid arguments' do
    before do
      stub_beds24(:post, 'bookings/messages', body: [saved])

      result
    end

    it_behaves_like 'successful call', value: -> { saved }

    it 'posts the message to the booking' do
      expect(a_beds24_request(:post, 'bookings/messages', body: [{ bookingId: 81, message: body }])).to have_been_made.once
    end

    context 'with an attachment' do
      let(:attachment) { { name: 'map.png', media_type: 'image/png', content: 'hello' } }

      it 'sends the file Base64 encoded' do
        message = { bookingId: 81, message: body, attachment: 'aGVsbG8=', attachmentName: 'map.png', attachmentMimeType: 'image/png' }

        expect(a_beds24_request(:post, 'bookings/messages', body: [message])).to have_been_made.once
      end
    end
  end

  context 'when Beds24 cannot reach the guest' do
    let(:message) { 'Messaging is not supported for this booking' }

    before { stub_beds24(:post, 'bookings/messages', body: [{ success: false, errors: [{ message: }] }]) }

    it_behaves_like 'failed call', failure_class: Beds24::ApiError
  end

  context 'with an attachment type no channel takes' do
    let(:attachment) { { name: 'notes.txt', media_type: 'text/plain', content: 'hello' } }
    let(:message) { 'attachment: unsupported_media_type' }
    let(:fatal) { true }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end

  context 'without a body' do
    let(:body) { ' ' }
    let(:message) { 'body: required' }
    let(:fatal) { true }

    it_behaves_like 'failed call', failure_class: Beds24::ArgumentError
  end
end
