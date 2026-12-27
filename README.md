# beds24-client

A Ruby client for the [Beds24 API V2](https://wiki.beds24.com/index.php/Category:API_V2). Each endpoint is one
operation class that returns a [dry-monads](https://dry-rb.org/gems/dry-monads/) `Result`. The gem handles access
tokens, throttling, retries and webhook key checks without Rails. Your app supplies credentials and can replace
the in-memory token store and rate limiter.

Requires Ruby 4.0 or later.

> **Status:** verified against a live Beds24 account with recorded VCR cassettes in `spec/fixtures/cassettes`.
> [Unverified behaviour](#unverified-behaviour) lists what still remains to be confirmed live.

## Installation

```ruby
# Gemfile
gem 'beds24-client'
```

Run `bundle install`. In a script, `require 'beds24'`. Apps that call `Bundler.require` can use the gem's
`beds24-client` entry point.

## Configuration

**Beds24 has no sandbox.** Use a test property for writes. For a single process, start with one
[refresh token](#access-tokens) and the default in-memory adapters:

```ruby
require 'beds24'

Beds24.configure do |config|
  config.credentials = { default: { refresh_token: ENV.fetch('BEDS24_REFRESH_TOKEN') } }
end
```

To check the active token's scopes and expiry, use `Beds24::AccessTokens::Show.new.call`. This makes a live
request. If the scope you need is missing, create a new invite code with that scope.

| Setting | Default | What it does |
| --- | --- | --- |
| `credentials` | `{}` | One or more credentials per priority lane, plus the webhook key. |
| `token_store` | `Beds24::MemoryTokenStore` | Holds one access token per credential slot. |
| `rate_limiter` | `Beds24::MemoryRateLimiter` | Counts requests per account and 5-minute window. |
| `slot_picker` | first slot | `->(slots, priority) { slot }`, called when a lane has several credentials. |
| `credit_limit` | `100` | Requests allowed per account in 5 minutes. Raise it if the account bought more credits. |
| `organization` | `nil` | Integration partners only: sent on authenticated requests, not on setup or token minting. |
| `base_url` | `https://api.beds24.com/v2/` | API root. |

A credential is a hash with these keys:

| Key | What it is |
| --- | --- |
| `refresh_token` | Mints the access tokens. Reads and writes within the scopes of its invite code. |
| `token` | A long life token, used in place of `refresh_token`. Beds24 makes these read-only. |
| `account` | Optional name of the Beds24 account. Slots with the same name share one credit window. |
| `credit_limit` | Optional limit for this slot, in place of `config.credit_limit`. |

### Access tokens

Create an **invite code** in the control panel (Settings > Marketplace > API) and choose its scopes. The code
works once, within 24 hours. Exchange it **before** configuring `credentials`. Add your secret store's save
step to this script before running it: the exchange consumes the code and the gem does not persist the result.

```ruby
require 'beds24'

tokens = Beds24::RefreshTokens::Create.new.call!(
  invite_code: ENV.fetch('BEDS24_INVITE_CODE'), device_name: 'my-app'
).value!
refresh_token = tokens.fetch(:refreshToken)
```

Save `refresh_token` in your secret store as `BEDS24_REFRESH_TOKEN`. Don't log the response: it also contains
an access token. The gem mints access tokens on demand, caches them for the returned `expiresIn` and refreshes
them within 10 minutes of expiry. It limits minting to once per minute per slot. If minting fails, the gem
can fall back to a still-valid stored token.

Beds24 drops a refresh token that has not been used for 30 days, and a long life token after 90.

The default store loses its tokens on exit. For multiple processes, set `config.token_store` to a shared store:

- `read(slot_key)` must return a token responding to `access_token` and `expires_at`, or `nil` if absent or expired.
- `save(slot_key:, access_token:, expires_at:)` must persist and return the token.

Slot keys come from the lane and position (`"default"` for one credential, `"default_0"`, `"default_1"` for two),
not the refresh token or account. Invalidate affected cached tokens when replacing or reordering credentials.

### Credits

Beds24 gives each account 100 credits per 5 minutes and prices every request by its weight. The gem cannot know a
price before sending, so it counts requests by account key. When that count reaches the current slot's `credit_limit`,
the limiter raises `Beds24::ThrottledError` before sending. Beds24 can exhaust credits sooner. A 429 returns
`Beds24::ApiError` without retrying; `error.retry_after` is the seconds left in the window if Beds24 sent the header.

`Beds24.last_credits` returns what Beds24 reported on the last response of the current fiber:

```ruby
Beds24.last_credits # => { remaining: 96.9, resets_in: 212, cost: 1.1 }
```

The memory limiter counts per process. With several processes, set `config.rate_limiter` to a shared limiter
implementing `throttle!(key:, threshold:, interval:)`. Once the threshold is reached, raise
`Beds24::ThrottledError.new(key:, threshold:, interval:, retry_after:)` without counting the refused call.

### Priority lanes and slots

Each key in `credentials` other than `webhook_key` is a lane. Requests run on `:default` unless wrapped:

```ruby
# Requires the :high lane configured below.
Beds24.with_priority(:high) do
  Beds24::Bookings::Show.new.call(booking_id: 81)
end
```

A lane with several credentials gets one slot per credential. Each slot has its own token, and `slot_picker` chooses
the slot for each request.

Beds24 counts credits per account, not per token. Two lanes on the same account therefore draw from the same 100
credits. Give them the same `account` and different limits to hold some credits back for the urgent lane:

```ruby
Beds24.configure do |config|
  config.credentials = {
    default: { refresh_token: ENV.fetch('BEDS24_REFRESH_TOKEN'), account: 'main', credit_limit: 80 },
    high: { refresh_token: ENV.fetch('BEDS24_HIGH_REFRESH_TOKEN'), account: 'main', credit_limit: 100 }
  }
end
```

At 80 requests across both lanes, only `:high` can continue, up to 100 total. Without `account`, the limiter
uses each slot's key, so those counters would be independent even though Beds24's credits are shared.

## Usage

Operations live under `Beds24::<Resource>::<Action>`. Build a fresh instance for every call:

```ruby
result = Beds24::Bookings::Show.new.call(booking_id: 81, include: %i[invoice_items info_items])

if result.success?
  result.value!   # => { id: 81, roomId: 70, status: 'confirmed', arrival: '2026-06-01', firstName: 'Tim', ... }
else
  result.failure  # => a Beds24::Error or a Faraday::Error
end
```

`call` catches `StandardError` and returns `Success(value)` or `Failure(error)`. `call!` raises the original
error on failure and still returns a `Success` on success. Use `call!(...).value!` for the value itself.
JSON objects use symbol keys in Beds24's own field names.

| Operation | What it does |
| --- | --- |
| `Bookings::Search` | Bookings by status, channel, room, property, dates, booking time or modification time. |
| `Bookings::Index`, `Bookings::Show` | Up to 100 bookings, or one, by id, in any status. |
| `Bookings::Create` | Creates a booking, or a blocked period with `status: 'black'`. |
| `Bookings::Update` | Changes any booking fields, info items and invoice items. |
| `Bookings::Status::Update`, `Status::Cancel` | Sets the status. |
| `Bookings::Dates::Update`, `Guests::Update`, `Relocate` | Dates and arrival time, guest counts, room and unit. |
| `Bookings::CustomFields::Update`, `Price::Update` | `custom1` to `custom10`, and the `price` field. |
| `Bookings::Recover` | Finds the booking a create left behind when its answer was lost. |
| `Bookings::InvoiceItems::Index` | The booking's charges and payments. |
| `Bookings::Payments::Index`, `Payments::Record` | Reads the payments, and adds one to the invoice. |
| `Bookings::Messages::Index`, `Messages::Since` | A booking's guest thread, or every recent message. |
| `Bookings::Messages::Create` | Sends the guest a message through the booking's channel. |
| `Properties::Index` | Properties with their room types, units, texts, offers and price rules. |
| `Rooms::Calendars::Show` | A room's days, split into available and unavailable, with price and stay limits. |
| `Rooms::Calendars::Update` | Sets a room's override (`blackout`, `none`, …) on a range of nights. Needs `write:inventory`. |
| `Channels::Airbnb::Reviews::Index` | A room's Airbnb reviews, normalized. |
| `Channels::BookingCom::Reviews::Index` | A property's Booking.com reviews, normalized. |
| `Webhooks::Index`, `Update`, `Sync`, `Verify` | Booking webhooks per property. |
| `AccessTokens::Upsert`, `AccessTokens::Show`, `RefreshTokens::Create` | Tokens. |

See the [public signatures](sig/beds24.rbs) for arguments and the [changelog](CHANGELOG.md) for release history.

### Writes

The next call creates a **real booking**. Choose a test room, dates in `YYYY-MM-DD` format and a price
in the property's currency. Each booking write sends one item and returns Beds24's result for it:

```ruby
result = Beds24::Bookings::Create.new.call(
  attributes: {
    roomId: Integer(ENV.fetch('BEDS24_TEST_ROOM_ID'), 10),
    arrival: ENV.fetch('BEDS24_TEST_ARRIVAL'),
    departure: ENV.fetch('BEDS24_TEST_DEPARTURE'),
    price: 4200
  }
)
booking_id = result.value!.dig(:new, :id) if result.success?
```

Beds24 answers 201 even when it refuses an item, and marks that item `success: false`. The gem turns that into a
`Failure(Beds24::ApiError)` whose message joins the item's errors. Beds24 also saves what it can: a booking with a
refused info item is still created. `error.partially_applied?` tells the two apart, and `error.raw_body` holds the
result, including the id of a booking that was created.

Two defaults to know before the first write:

- Beds24 prices nothing it is sent. Pass `price`, `invoiceItems` or `actions: { autoInvoiceItemCharge: true }`.
- The booking webhook stays silent for a booking written through the API unless you pass
  `actions: { allowWebhooks: true }`.

### Errors

| Class | Raised when |
| --- | --- |
| `Beds24::ArgumentError` | The arguments are unusable. Raised before any request. |
| `Beds24::ApiError` | Beds24 answered with an error, or refused an item inside a 201. `#status`, `#code`, `#retry_after` and `#raw_body` hold the details. |
| `Beds24::ThrottledError` | The rate limiter refused the request. Nothing was sent. |
| `Beds24::Error` | The parent of the three above, also raised for refusals inside an operation. |

`fatal` defaults to `false` and is set explicitly by some operations. A false value does not mean a retry is safe.

### Retries

The client retries network failures and 502, 503 and 504 answers with backoff, on GET only. Every write is a POST and
is sent once: a repeated create makes a second booking, and a repeated message or payment a duplicate. After a failed
write, these helpers tell you what happened:

```ruby
Beds24.unapplied?(error)        # not applied; correct any permanent rejection before retrying
Beds24.delivery_unknown?(error) # it may have taken, so read back before retrying
Beds24.retryable_read?(error)   # a read failed for a reason a retry can fix
```

`Bookings::Recover` is the read-back for a create: it finds a booking by room and dates, and by any field you set on
it, such as an id of your own in `custom1`.

### Webhooks

Beds24 calls one URL per property. It does not sign the body. Set `webhook_key` in your startup configuration
so the gem registers `X-Beds24-Webhook-Key`. Without a key, registration leaves any existing custom header
alone and `Verify` rejects deliveries.

```ruby
Beds24.configure do |config|
  config.credentials[:webhook_key] = ENV.fetch('BEDS24_WEBHOOK_KEY')
end
```

`Webhooks::Sync` **writes** settings. Omitting `property_ids` or passing `[]` removes the filter and targets
all accessible properties. The default version is `twoWithPersonalData`. To limit the change and omit personal
data, provide a nonempty list of test property IDs and select `twoNoPersonalData`:

```ruby
Beds24::Webhooks::Sync.new.call(
  url: ENV.fetch('BEDS24_WEBHOOK_URL'),
  property_ids: [Integer(ENV.fetch('BEDS24_TEST_PROPERTY_ID'), 10)],
  version: 'twoNoPersonalData'
)
```

In the receiving endpoint, check `Beds24::Webhooks::Verify.new.call(headers: request.headers)` and reject
a `Failure` before processing the delivery.

A delivery carries no signature over its body and no nonce, so a captured one can be replayed. Treat it as a hint and
read the booking back with `Bookings::Show`. Deliveries arrive about a minute after the event and carry a `retries` count, so
expect duplicates. The inventory webhook (`SYNC_ROOM`) is set up in the control panel only.

## Unverified behaviour

These points come from Beds24's OpenAPI file or wiki and have not yet been confirmed against a live account:

- The status and body Beds24 answers when the credits run out. The gem treats a 429, or the message "Usage limit
  exceeded", as throttled.
- `Rooms::Calendars::Update`: that `override: "blackout"` closes the nights and `override: "none"` reopens them,
  leaving their prices and availability as they were.
- Live 200 responses for `Rooms::Calendars::Show` (requires the `read:inventory` scope and room prices) and reading
  `invoiceItems` (requires the `read:bookings-financial` scope).

## Type signatures

The gem ships RBS for its public API in `sig/beds24.rbs`. `rbs collection install` picks it up from your
`Gemfile.lock`, so Steep sees it with no extra setup.

## Development

Use the Ruby version in [.ruby-version](.ruby-version) and Bundler. No live credentials are needed for the specs.

```sh
bundle install
bundle exec rake        # specs and RuboCop
bundle exec rspec       # specs only
bundle exec rubocop -A  # autocorrect; review every change
```

The specs run offline. Unit specs stub Beds24 with WebMock, and contract specs replay recorded VCR cassettes from
`spec/fixtures/cassettes`. Recording new cassettes needs a refresh token for a Beds24 account. The `token`,
`refreshToken` and `code` headers and minted tokens are filtered on recording. Before committing, check both
requests and responses for secrets, including webhook `customHeader` values, guest names, contact details and IPs.

## Releasing

1. Bump `Beds24::VERSION` in `lib/beds24/version.rb` and move the `Unreleased` notes in `CHANGELOG.md` under the new
   version.
2. Commit and run `bundle exec rake`.
3. Run `gem signin` once per machine. The gem requires MFA, so every push asks for a one-time code.
4. Run `bundle exec rake release`. It builds `pkg/beds24-client-<version>.gem`, tags `v<version>`, pushes the branch
   and the tag, and pushes the gem to RubyGems.

## License

MIT. See [LICENSE](LICENSE).
