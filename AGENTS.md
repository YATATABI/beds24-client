# Repository Guidelines

`beds24-client` (module `Beds24`, `require 'beds24'`) is a host-agnostic Ruby client for the Beds24 API V2. It has no
Rails dependency; the host injects credentials, a token store, a rate limiter and a slot picker via `Beds24.configure`
(`lib/beds24/config.rb`). README is the public guide and holds the release steps.

## Layout

- `lib/beds24/client.rb` holds the module-level wire API (`Beds24.connection`, `Beds24.do_request`, priority and slot
  handling, response and error classification); `lib/beds24/credits.rb` the credit limit and `Beds24.last_credits`.
  Throttling policy lives in the injected `Beds24.config.rate_limiter` (`Beds24::MemoryRateLimiter` by default).
- `lib/beds24/operation.rb` is the monadic base: `#call` returns a Result; `#call!` raises the failure or returns
  the `Success`. Use `#call!(...).value!` to unwrap it.
- One operation per file, `lib/beds24/<resource>/<action>.rb`, namespaced `Beds24::<Resource>::<Action>`.

## Boundary

- Payload ↔ domain mappers stay in the host: they translate domain statuses, channels and currencies,
  which is host vocabulary. The gem speaks wire vocabulary only (bookings, properties, rooms, `roomId`).
- Token persistence stays in the host, behind the injected `token_store`.
- Error reporting stays in the host: an operation returns `Failure(error)`; the host's operation
  wrapper decides what to report.
- No `Rails`, no app constants: the gem stays framework-free. ActiveSupport core extensions are fine.
- All HTTP and response normalization stays in `Beds24`'s module functions and the operations; no wire decision
  leaks past the operation boundary.

## Commands

- `bundle exec rspec` runs offline; `bundle exec rake` runs spec and rubocop. `bundle exec rubocop -A` autocorrects:
  review every change.

## Coding style

- Operations: `include Beds24::Operation`, `def call(...)`, return `Dry::Monads::Result`, invoke with a fresh
  instance (`Op.new.call(...)` / `Op.new.call!(...)`).
- Validate arguments before any network call (e.g. `argument! booking_id: :required if booking_id.blank?`).
- Read with the private `request(method, path, params, **options)`: it returns the parsed body and raises a
  rejection's `ApiError`, which `#call` returns as the `Failure`. Write one item with
  `write(path, item)`: it posts `[item]` and returns the first result on success. A refused item raises
  `ApiError` even in a 201. Check `partially_applied?` before assuming nothing was saved.
- Build edits to an existing booking on `Bookings::Update` (`POST /bookings`). Creation omits the booking ID;
  messages use `POST /bookings/messages`.
- Read the [Beds24 skill](.agents/skills/beds24/SKILL.md) before changing endpoints, webhooks, tokens or credit
  handling, making a live call or recording a cassette.

## Testing

- RSpec + WebMock mirroring the source tree (`spec/beds24/<resource>/<action>_spec.rb`); contract specs replay VCR
  cassettes from `spec/fixtures/cassettes`. Beds24 has no sandbox: stub responses in the shapes of Beds24's OpenAPI
  file with `stub_beds24` and assert requests with `a_beds24_request(method, path, query:, body:)`.
- `spec_helper` configures `Beds24` before each example with test refresh tokens and a memory token store holding
  unexpired test tokens for the default lane.
- Move confirmed behaviour out of the README's [unverified list](README.md#unverified-behaviour). Record
  endpoint-specific details in the operation's comment and cross-endpoint rules in the skill.

## Commits and pull requests

- Commits: short, imperative subject with a conventional prefix: `feat:`, `fix:`, `chore:`,
  `dev:`, `misc:`, `test:`, `docs:`. Use scoped subjects when useful (e.g., `feat(bookings): …`).
- PR titles and bodies follow the `coexist` skill (github.com/Paul-Bob/coexist). `bundle exec rake` passes before review.
