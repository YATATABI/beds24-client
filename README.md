# beds24-client

A Ruby client for the [Beds24 API V2](https://wiki.beds24.com/index.php/Category:API_V2). Each endpoint is one
operation class that returns a [dry-monads](https://dry-rb.org/gems/dry-monads/) `Result`. The gem handles access
tokens, the credit limit, retries and the webhook key. It does not depend on Rails, only on ActiveSupport and Faraday.
Your app supplies the credentials, the token storage and the rate limiter.

Requires Ruby 4.0 or later.

> **Status:** the gem has not yet run against a live Beds24 account. Beds24 has no sandbox, so the specs stub responses
> built from [Beds24's OpenAPI file](https://beds24.com/api/v2/apiV2.yaml). [Unverified behaviour](#unverified-behaviour)
> lists what to confirm on the first live calls.

## Installation

```ruby
# Gemfile
gem 'beds24-client'
```

Bundler loads it for you. Outside Bundler, `require 'beds24'`.

## Configuration

```ruby
Beds24.configure do |config|
  config.credentials = {
    default: [{ refresh_token: ENV.fetch('BEDS24_REFRESH_TOKEN') }],
    high: [{ refresh_token: ENV.fetch('BEDS24_HIGH_REFRESH_TOKEN') }],
    webhook_key: ENV.fetch('BEDS24_WEBHOOK_KEY')
  }
  config.token_store = MyTokenStore.new
  config.rate_limiter = MyRateLimiter.new
end
```

| Setting | Default | What it does |
| --- | --- | --- |
| `credentials` | `{}` | One or more credentials per priority lane, plus the webhook key. |
| `token_store` | `Beds24::MemoryTokenStore` | Holds one access token per credential slot. |
| `rate_limiter` | `Beds24::MemoryRateLimiter` | Counts requests per account and 5-minute window. |
| `slot_picker` | first slot | `->(slots, priority) { slot }`, called when a lane has several credentials. |
| `credit_limit` | `100` | Requests allowed per account in 5 minutes. Raise it if the account bought more credits. |
| `organization` | `nil` | Integration partners only: sent as the `organization` header on every request. |
| `base_url` | `https://api.beds24.com/v2/` | API root. |

A credential is a hash with these keys:

| Key | What it is |
| --- | --- |
| `refresh_token` | Mints the access tokens. Reads and writes within the scopes of its invite code. |
| `token` | A long life token, used in place of `refresh_token`. Beds24 makes these read-only. |
| `account` | Optional name of the Beds24 account. Slots with the same name share one credit window. |
| `credit_limit` | Optional limit for this slot, in place of `config.credit_limit`. |

### Access tokens

Beds24 has three credentials. You create an **invite code** in the control panel (Settings > Marketplace > API) and
choose its scopes there. The code works once, within 24 hours, and buys a **refresh token**:

```ruby
Beds24::RefreshTokens::Create.new.call(invite_code: 'the code', device_name: 'my-app').value!
# => { refreshToken: '…', token: '…', expiresIn: 86400 }
```

Store the refresh token and put it in `credentials`. The gem trades it for an **access token** when it needs one,
keeps that token in the token store for the life Beds24 gave it (24 hours) and renews it 10 minutes ahead. Minting
spends credits, so a failed mint is not repeated for a minute; the stored token stays in use while it is valid.

Beds24 drops a refresh token that has not been used for 30 days, and a long life token after 90.
`Beds24::AccessTokens::Show.new.call` returns the scopes and expiry Beds24 holds for the current token.

The default memory store loses its tokens when the process exits. Once you run more than one process, inject a shared
store:

```ruby
class MyTokenStore
  # Returns an object that responds to #access_token and #expires_at, or nil when no live token is stored.
  def read(slot_key); end

  # Persists the token and returns an object that responds to #access_token.
  def save(slot_key:, access_token:, expires_at:); end
end
```

### Credits

Beds24 gives each account 100 credits per 5 minutes and prices every request by its weight. The gem cannot know a
price before it sends, so it counts requests: once a slot has sent `credit_limit` requests in 5 minutes the limiter
raises `Beds24::ThrottledError` and the request is never sent. Beds24 has the last word. When it answers 429 the
gem returns the `Beds24::ApiError` at once, without retrying, and `error.retry_after` holds the seconds left in the
window.

`Beds24.last_credits` returns what Beds24 reported on the last response of the current fiber:

```ruby
Beds24.last_credits # => { limit: 100, remaining: 97, resets_in: 212, cost: 3 }
```

The memory limiter counts per process. With several processes, inject one backed by Redis or your cache:

```ruby
class MyRateLimiter
  # Raises Beds24::ThrottledError.new(key:, threshold:, interval:, retry_after:) once threshold calls
  # were let through for key within interval. A refused call must not be counted.
  def throttle!(key:, threshold:, interval:); end
end
```

### Priority lanes and slots

Each key in `credentials` other than `webhook_key` is a lane. Requests run on `:default` unless wrapped:

```ruby
Beds24.with_priority(:high) do
  Beds24::Bookings::Status::Cancel.new.call(booking_id: 81)
end
```

A lane with several credentials gets one slot per credential. Each slot has its own token, and `slot_picker` chooses
the slot for each request.

Beds24 counts credits per account, not per token. Two lanes on the same account therefore draw from the same 100
credits. Give them the same `account` and different limits to hold some credits back for the urgent lane:

```ruby
config.credentials = {
  default: { refresh_token: imports_token, account: 'main', credit_limit: 80 },
  high: { refresh_token: writes_token, account: 'main', credit_limit: 100 }
}
```

Both lanes count into one window. Background work stops at 80 requests and leaves the last 20 to `:high`.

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

`call` never raises. It returns `Success(value)` or `Failure(error)`. `call!` returns the `Success` and raises the
error where `call` would return a `Failure`. Response bodies come back as hashes with symbol keys, in Beds24's own
field names.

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
| `Channels::Airbnb::Reviews::Index` | A room's Airbnb reviews, normalized. |
| `Channels::BookingCom::Reviews::Index` | A property's Booking.com reviews, normalized. |
| `Webhooks::Index`, `Update`, `Sync`, `Verify` | Booking webhooks per property. |
| `AccessTokens::Upsert`, `AccessTokens::Show`, `RefreshTokens::Create` | Tokens. |

[CHANGELOG.md](CHANGELOG.md) describes each one.

### Writes

Beds24 creates and updates through one POST per resource. The write operations return Beds24's result for the item:

```ruby
Beds24::Bookings::Create.new.call(attributes: { roomId: 70, arrival: '2026-06-01', departure: '2026-06-04', price: 4200 }).value!
# => { success: true, new: { id: 81, ... } }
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

`error.fatal` is true for a refusal that no retry can fix.

### Retries

The client retries network failures and 502, 503 and 504 answers with backoff, on GET only. Every write is a POST and
is sent once: a repeated create makes a second booking, and a repeated message or payment a duplicate. After a failed
write, these helpers tell you what happened:

```ruby
Beds24.unapplied?(error)        # the write certainly did not take, so a retry is safe
Beds24.delivery_unknown?(error) # it may have taken, so read back before retrying
Beds24.retryable_read?(error)   # a read failed for a reason a retry can fix
```

`Bookings::Recover` is the read-back for a create: it finds a booking by room and dates, and by any field you set on
it, such as an id of your own in `custom1`.

### Webhooks

Beds24 calls one URL per property when a booking is made, changes its dates or status, or receives a message. It signs
nothing. The only proof of origin is a header you choose, so the gem registers the webhook with your `webhook_key` in
an `X-Beds24-Webhook-Key` header and checks it on every delivery:

```ruby
Beds24::Webhooks::Sync.new.call(url: 'https://app.example.com/webhooks/beds24')
# => Success({ created: [7], updated: [8], unchanged: [9] }), property ids by what was done

Beds24::Webhooks::Verify.new.call(headers: request.headers)
# => Success(true), or a Failure when the header is missing or does not match
```

A delivery carries no signature over its body and no nonce, so a captured one can be replayed. Treat it as a hint and
read the booking back with `Bookings::Show`. Deliveries arrive about a minute after the event and carry a `retries` count, so
expect duplicates. The inventory webhook (`SYNC_ROOM`) is set up in the control panel only.

## Unverified behaviour

These points come from Beds24's OpenAPI file or wiki and have not been confirmed against a live account:

- The keys inside a write result's `new` and `modified`. The docs say they hold the new booking's id.
- `Webhooks::Index`, `Update` and `Sync` use the `webhooks` object of a property, which the OpenAPI file defines and
  the wiki does not mention. The wiki describes the control panel only.
- The status and body Beds24 answers when the credits run out. The gem treats a 429, or the message "Usage limit
  exceeded", as throttled.
- Whether `GET /bookings` with ids returns past bookings without a date filter. The docs say only that upcoming
  bookings are the default.
- Whether the `From` and `To` date filters are inclusive, and the time zone of `modifiedFrom` and `modifiedTo`. The
  gem sends times in UTC.
- A timestamp without an offset is read as UTC.
- A list is sent as a repeated query key (`id=1&id=2`), the OpenAPI default.

## Type signatures

The gem ships RBS for its public API in `sig/beds24.rbs`. `rbs collection install` picks it up from your
`Gemfile.lock`, so Steep sees it with no extra setup.

## Development

```sh
bundle install
bundle exec rake        # specs and RuboCop
bundle exec rspec       # specs only
bundle exec rubocop -A  # autocorrect; review every change
```

The specs run offline. They stub Beds24 with WebMock, using the response shapes of the OpenAPI file. VCR is configured
for recorded cassettes in `spec/fixtures/cassettes`; recording one needs a refresh token for a Beds24 account. The
`token` and `refreshToken` headers and any minted token are scrubbed on recording. Scrub guest names and contact
details yourself before you commit a cassette.

## Releasing

1. Bump `Beds24::VERSION` in `lib/beds24/version.rb` and move the `Unreleased` notes in `CHANGELOG.md` under the new
   version.
2. Commit and run `bundle exec rake`.
3. Run `gem signin` once per machine. The gem requires MFA, so every push asks for a one-time code.
4. Run `bundle exec rake release`. It builds `pkg/beds24-client-<version>.gem`, tags `v<version>`, pushes the branch
   and the tag, and pushes the gem to RubyGems.

## License

MIT. See [LICENSE](LICENSE).
