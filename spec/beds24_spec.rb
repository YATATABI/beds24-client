RSpec.describe Beds24 do
  def api_error(status, body: { success: false, type: 'error', code: status, error: 'Nope' })
    Beds24::ApiError.new(instance_double(Faraday::Response, status:, body:, headers: {}))
  end

  describe '.do_request' do
    subject(:response) { described_class.do_request(request_method, path, params, retries:) }

    let(:request_method) { :get }
    let(:path) { 'bookings' }
    let(:params) { { id: [1, 2], includeInvoiceItems: true } }
    let(:retries) { 3 }

    context 'when Beds24 answers a list' do
      before do
        credits = { 'X-FiveMinCreditLimit' => '100', 'X-FiveMinCreditLimit-Remaining' => '97', 'X-FiveMinCreditLimit-ResetsIn' => '212', 'X-RequestCost' => '3' }

        stub_beds24(:get, path, body: beds24_list('booking', [{ id: 1 }, { id: 2 }]), headers: credits)
      end

      it 'sends the access token in the token header and a list as a repeated key' do
        expect(response).to be_success_monad
        expect(a_beds24_request(:get, path, headers: { 'token' => 'test-access-token' }, query: { 'id' => %w[1 2], 'includeInvoiceItems' => 'true' })).to have_been_made.once
      end

      it 'keeps the credits Beds24 reported' do
        response

        expect(described_class.last_credits).to eq(limit: 100, remaining: 97, resets_in: 212, cost: 3)
      end

      context 'with an organization' do
        before { described_class.config.organization = 'partner-org' }

        it 'sends the organization header' do
          response

          expect(a_beds24_request(:get, path, headers: { 'organization' => 'partner-org' })).to have_been_made.once
        end
      end
    end

    context 'when Beds24 refuses the request' do
      before { stub_beds24(:get, path, status: 401, body: { success: false, type: 'error', code: 401, error: 'Token not valid' }) }

      it 'fails with the status and message Beds24 answered' do
        expect(response.failure).to be_a(described_class::ApiError).and have_attributes(status: 401, code: 401, message: 'Token not valid')
      end
    end

    context 'when the credits are used up' do
      before do
        stub_beds24(:get, path, status: 429, body: { success: false, code: 429, error: 'Usage limit exceeded in last 5 minutes' },
                                headers: { 'X-FiveMinCreditLimit-ResetsIn' => '140' })
      end

      it 'fails at once with the seconds left in the window' do
        expect(response.failure).to have_attributes(status: 429, throttled?: true, retry_after: 140)
        expect(a_beds24_request(:get, path)).to have_been_made.once
      end
    end

    context 'when a gateway error clears on the second attempt' do
      before do
        allow_any_instance_of(Faraday::Retry::Middleware).to receive(:sleep) # rubocop:disable RSpec/AnyInstance
        stub_request(:get, beds24_pattern(path))
          .to_return({ status: 502, body: '' }, { status: 200, body: beds24_list('booking', []).to_json, headers: Beds24Stubs::JSON_HEADERS })
      end

      it 'retries the read' do
        expect(response).to be_success_monad
        expect(a_beds24_request(:get, path)).to have_been_made.twice
      end

      context 'with retries: 0' do
        let(:retries) { 0 }

        it 'sends the request once' do
          expect(response.failure).to have_attributes(status: 502, transient?: true)
          expect(a_beds24_request(:get, path)).to have_been_made.once
        end
      end
    end

    context 'with a write' do
      let(:request_method) { :post }
      let(:params) { [{ id: 1, status: 'cancelled' }] }

      context 'when Beds24 saves the item' do
        before { stub_beds24(:post, path, body: [{ success: true, modified: { id: 1, status: 'cancelled' } }]) }

        it 'posts the items as a JSON array' do
          expect(response).to be_success_monad
          expect(a_beds24_request(:post, path, body: params)).to have_been_made.once
        end
      end

      context 'when Beds24 refuses the item inside a 201' do
        before { stub_beds24(:post, path, body: [{ success: false, errors: [{ action: 'update', field: 'id', message: 'Booking not found' }] }]) }

        it 'fails with the item error' do
          expect(response.failure).to have_attributes(status: 201, message: 'Booking not found', refused_items?: true, permanent_rejection?: true)
        end
      end

      context 'when a gateway error answers' do
        before { stub_request(:post, beds24_pattern(path)).to_return(status: 502, body: '') }

        it 'sends the write once' do
          expect(response.failure).to have_attributes(status: 502)
          expect(a_beds24_request(:post, path)).to have_been_made.once
        end
      end
    end

    context 'with a query beside the body' do
      subject(:response) { described_class.do_request(:patch, 'bookings/messages', { read: true }, query: { bookingId: 7 }) }

      before { stub_request(:patch, beds24_pattern('bookings/messages')).to_return(status: 200, body: '') }

      it 'sends both' do
        expect(response).to be_success_monad
        expect(a_beds24_request(:patch, 'bookings/messages', query: { 'bookingId' => '7' }, body: { read: true })).to have_been_made.once
      end
    end
  end

  describe '.with_priority' do
    before { described_class.config.token_store.save(slot_key: 'high', access_token: 'high-access-token', expires_at: Time.now + 3600) }

    it 'authenticates with the token of the priority' do
      expect(described_class.with_priority(:high) { described_class.auth_token }).to eq('high-access-token')
    end

    it 'restores the previous priority' do
      expect { described_class.with_priority(:high) { nil } }.not_to change(described_class, :auth_token).from('test-access-token')
    end

    context 'when the default window is used up' do
      before do
        stub_beds24(:get, 'properties', body: beds24_list('property', []))

        key = described_class.rate_limit_key
        100.times { described_class.config.rate_limiter.throttle!(key:, threshold: 100, interval: 5.minutes) }
      end

      it 'keeps a separate window per slot' do
        expect(described_class.with_priority(:high) { described_class.do_request(:get, 'properties') }).to be_success_monad
        expect { described_class.do_request(:get, 'properties') }.to raise_error(Beds24::ThrottledError, /beds24_http_limit_default_0/)
      end
    end

    context 'when two priorities share an account' do
      before do
        stub_beds24(:get, 'properties', body: beds24_list('property', []))

        described_class.configure do |beds24|
          beds24.credentials = {
            default: { refresh_token: 'default-refresh-token', account: 'main', credit_limit: 2 },
            high: { refresh_token: 'high-refresh-token', account: 'main', credit_limit: 3 }
          }
          %w[default high].each { |key| beds24.token_store.save(slot_key: key, access_token: 'test-access-token', expires_at: Time.now + 3600) }
        end

        2.times { described_class.do_request(:get, 'properties') }
      end

      it 'counts them in one window and leaves the higher limit its reserve' do
        expect { described_class.do_request(:get, 'properties') }.to raise_error(Beds24::ThrottledError, /beds24_http_limit_main/)
        expect(described_class.with_priority(:high) { described_class.do_request(:get, 'properties') }).to be_success_monad
      end
    end
  end

  describe '.token_slots' do
    subject(:slots) { described_class.token_slots(:high) }

    context 'with a single credentials hash' do
      before { described_class.configure { |beds24| beds24.credentials = { high: { refresh_token: 'rt' } } } }

      it 'returns one slot keyed by the bare priority name' do
        expect(slots).to eq([{ key: 'high', refresh_token: 'rt', token: nil, account: 'high', credit_limit: 100 }])
      end
    end

    context 'with an array of credentials' do
      before do
        described_class.configure { |beds24| beds24.credentials = { high: [{ refresh_token: 'a' }, { token: 'long-life', account: 'sub', credit_limit: 200 }] } }
      end

      it 'returns one indexed slot per credential' do
        expect(slots).to eq(
          [
            { key: 'high_0', refresh_token: 'a', token: nil, account: 'high_0', credit_limit: 100 },
            { key: 'high_1', refresh_token: nil, token: 'long-life', account: 'sub', credit_limit: 200 }
          ]
        )
      end
    end
  end

  describe '.pick_slot' do
    before do
      counter = 0

      described_class.configure do |beds24|
        beds24.credentials = { high: [{ refresh_token: 'a' }, { refresh_token: 'b' }] }
        beds24.slot_picker = ->(slots, _priority) { slots.fetch((counter += 1) % slots.size) }
      end
    end

    it 'round-robins evenly across the pool via the injected picker' do
      expect(Array.new(4) { described_class.pick_slot(:high)[:key] }).to eq(%w[high_1 high_0 high_1 high_0])
    end
  end

  describe '.parse_time' do
    it 'reads a timestamp without an offset as UTC' do
      expect(described_class.parse_time('2026-03-01T10:15:30')).to eq(Time.utc(2026, 3, 1, 10, 15, 30))
      expect(described_class.parse_time('2026-03-01T10:15:30+09:00')).to eq(Time.utc(2026, 3, 1, 1, 15, 30))
      expect(described_class.parse_time(nil)).to be_nil
    end
  end

  describe '.unapplied?' do
    it 'holds for failures that prove the write never took and leaves open whether a server error, a timeout or a lost connection landed' do
      expect(described_class.unapplied?(api_error(400))).to be(true)
      expect(described_class.unapplied?(api_error(429))).to be(true)
      expect(described_class.unapplied?(Beds24::ThrottledError.new(key: :beds24_limit, threshold: 100, interval: 300, retry_after: 30))).to be(true)
      expect(described_class.unapplied?(api_error(500))).to be(false)
      expect(described_class.unapplied?(Faraday::TimeoutError.new)).to be(false)
      expect(described_class.unapplied?(Faraday::ConnectionFailed.new)).to be(false)
    end

    it 'holds for a refused item only when Beds24 saved nothing of the request' do
      refused = { success: false, errors: [{ message: 'Room not found' }] }

      expect(described_class.unapplied?(api_error(201, body: [refused]))).to be(true)
      expect(described_class.unapplied?(api_error(201, body: [refused, { success: true, new: { id: 2 } }]))).to be(false)
      expect(described_class.unapplied?(api_error(201, body: [refused.merge(new: { id: 1 })]))).to be(false)
    end
  end

  describe '.retryable_read?' do
    it 'retries authentication, rate limits, request timeouts and server errors' do
      [401, 403, 408, 429, 500, 503].each do |status|
        expect(described_class.retryable_read?(api_error(status))).to be(true)
      end
    end

    it 'retries transport failures' do
      [Faraday::TimeoutError, Faraday::ConnectionFailed].each do |error_class|
        expect(described_class.retryable_read?(error_class.new)).to be(true)
      end
    end

    it 'refuses permanent rejections and local errors' do
      [400, 404, 422].each do |status|
        expect(described_class.retryable_read?(api_error(status))).to be(false)
      end
      expect(described_class.retryable_read?(Beds24::ArgumentError.new('booking_id: required'))).to be(false)
    end
  end

  describe '.delivery_unknown?' do
    it 'holds for a server error, a timeout or a partly saved write and not for a rejection or a failure before the request' do
      expect(described_class.delivery_unknown?(api_error(500))).to be(true)
      expect(described_class.delivery_unknown?(Faraday::TimeoutError.new)).to be(true)
      expect(described_class.delivery_unknown?(api_error(201, body: [{ success: false, new: { id: 1 }, errors: [{ message: 'Invalid info item' }] }]))).to be(true)
      expect(described_class.delivery_unknown?(api_error(400))).to be(false)
      expect(described_class.delivery_unknown?(Beds24::ArgumentError.new('booking_id: required'))).to be(false)
    end
  end
end
