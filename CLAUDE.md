# Repository Guidelines

`beds24-client` (module `Beds24`, `require 'beds24'`) is a host-agnostic Ruby client for the Beds24 API V2. It has no
Rails dependency; the host injects credentials, a token store, a rate limiter and a slot picker via `Beds24.configure`.
README is the public guide and holds the release steps.

## Project Structure

- `lib/beds24.rb` — entry point: requires, and the `Beds24.configure`/`Beds24.config` accessors.
- `lib/beds24/client.rb` — the module-level wire API: `Beds24.connection`, `Beds24.do_request`,
  priority/slot handling (`with_priority`, `current_slot`, `pick_slot`), response and error
  classification (`successful_response?`, `retryable_read?`, `unapplied?`, `delivery_unknown?`).
- `lib/beds24/credits.rb` — the credit limit, its response headers and `Beds24.last_credits`.
- `lib/beds24/authentication_middleware.rb` — sets the `token` and `organization` headers.
- `lib/beds24/rate_limiter_middleware.rb` — Faraday middleware; throttling policy lives in the
  injected `Beds24.config.rate_limiter` (`Beds24::MemoryRateLimiter` by default).
- `lib/beds24/config.rb` — injected `credentials` (priority slots + `webhook_key`), `token_store`,
  `rate_limiter`, `slot_picker`, `credit_limit`, `organization`, `base_url`.
- `lib/beds24/operation.rb` — the monadic base (`#call` returns a Result, `#call!` unwraps/raises).
- `lib/beds24/<resource>/<action>.rb` — one operation per file, namespaced `Beds24::<Resource>::<Action>`.
- `spec/` — RSpec + WebMock; `spec/support/beds24_stubs.rb` holds the stub helpers.

## Boundary

- Payload ↔ domain mappers stay in the host: they translate domain statuses, channels and currencies,
  which is host vocabulary. The gem speaks wire vocabulary only (bookings, properties, rooms, `roomId`).
- Token persistence stays in the host, behind the injected `token_store`.
- Error reporting stays in the host: an operation returns `Failure(error)`; the host's operation
  wrapper decides what to report.

## Build, Test, and Development Commands

- Setup: `bundle install`.
- Test: `bundle exec rspec` (offline) or `bundle exec rake` (spec + rubocop).
- Lint: `bundle exec rubocop` (or `-A` to autocorrect — review every change).

## Coding Style & Conventions

- Ruby: 2-space indent; `snake_case` methods/vars; `CamelCase` classes.
- Operations: `Beds24::<Resource>::<Action>`, `include Beds24::Operation`, `def call(...)`,
  return `Dry::Monads::Result`, invoke with a fresh instance (`Op.new.call(...)` / `Op.new.call!(...)`).
- Validate arguments up front with `argument!` (e.g. `argument! booking_id: :required`) before
  any network call.
- Read with the private `request(method, path, params, **options)`: it returns the parsed body and raises a
  rejection's `ApiError`, which `#call` returns as the `Failure`. Write one item with
  `write(path, item)`: Beds24 takes an array on every POST and answers one result per item; `write` returns
  that result. Wrap the value in `Success(...)`.
- Every booking change is a `POST /bookings`: build new booking operations on `Bookings::Update`.
- Keep all HTTP and response normalization in `Beds24`'s module functions and the operations; never
  leak wire decisions past the operation boundary.
- No `Rails`, no app constants — the gem stays framework-free (host injects config). ActiveSupport
  core extensions are fine.
- Beds24 behaviour notes live in the `beds24` skill (`.agents/skills/beds24`); read it before
  changing endpoints, webhooks or token handling.

## Testing Guidelines

- Stack: RSpec + WebMock, with VCR configured for cassettes in `spec/fixtures/cassettes`. Beds24 has no sandbox;
  until cassettes are recorded, stub responses in the shapes of Beds24's OpenAPI file with `stub_beds24` and assert
  requests with `a_beds24_request(method, path, query:, body:)`.
- `spec_helper` configures `Beds24` before each example with test refresh tokens and a memory token store holding a
  live token.
- Mirror the source tree: `spec/beds24/<resource>/<action>_spec.rb`.
- A behaviour confirmed live moves out of the README's "Unverified behaviour" list and into the skill.

## Commit & Pull Request Guidelines

- Commits: short, imperative subject with a conventional prefix: `feat:`, `fix:`, `chore:`,
  `dev:`, `misc:`, `test:`, `docs:`. Use scoped subjects when useful (e.g., `feat(bookings): …`).
- PRs: clear description, linked issues, and a brief test plan. Ensure `bundle exec rake` passes.
