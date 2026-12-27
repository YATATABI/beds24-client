# Changelog

## [Unreleased]

## [0.1.0] - 2026-12-27

First version of `beds24-client` for the Beds24 API V2.

### Added

- `Beds24.configure` for credentials per priority lane, the token store, the rate limiter, the slot picker, the credit
  limit and the partner `organization` header. No Rails dependency.
- Wire API on the `Beds24` module: `connection`, `do_request`, `with_priority` lanes, credential slots (`token_slots`,
  `pick_slot`), the error helpers `retryable_read?`, `unapplied?` and `delivery_unknown?`, `last_credits`,
  `parse_time` and `webhook_key`.
- Authentication through the `token` header, with one stored access token per slot. A credential holds a
  `refresh_token`, or a read-only long life `token`.
- Credit limit: `credit_limit` requests (100 by default) per account and 5 minutes. Slots that name the same `account`
  share one window, and a per-credential `credit_limit` holds credits back for another lane. A 429 is returned at once
  with `ApiError#retry_after`.
- Retries of network failures and 502, 503 and 504 answers on GET only. Writes are sent once.
- `ApiError` reads the error envelope and the per-item results of a write: `status`, `code`, `retry_after`,
  `throttled?`, `refused_items?`, `partially_applied?`, `retryable_non_delivery?`, `permanent_rejection?`, `transient?`.
- `sig/beds24.rbs` declaring the public API.
- Operations, each returning a dry-monads `Result`:
  - `AccessTokens::Upsert` (`GET /authentication/token`), `AccessTokens::Show` (`GET /authentication/details`) and
    `RefreshTokens::Create` (`GET /authentication/setup`).
  - Bookings: `Search`, `Index`, `Show` (`GET /bookings`); `Create`, `Update`, `Relocate`, `Status::Update`,
    `Status::Cancel`, `Dates::Update`, `Guests::Update`, `CustomFields::Update`, `Price::Update` (`POST /bookings`);
    `Recover`.
  - Invoices: `Bookings::InvoiceItems::Index`, `Bookings::Payments::Index`, `Bookings::Payments::Record`.
  - Messages: `Bookings::Messages::Index`, `Since` (`GET /bookings/messages`) and `Create`
    (`POST /bookings/messages`), with one attachment per message.
  - `Properties::Index` (`GET /properties`).
  - `Rooms::Calendars::Show` (`GET /inventory/rooms/calendar`): the days of a room as `available` and `unavailable`,
    each with `price`, `min_nights`, `max_nights`, `units`, `check_in` and `check_out`.
  - `Rooms::Calendars::Update` (`POST /inventory/rooms/calendar`): sets a room's `override` (`blackout`, `none` and the
    check-in and check-out closures) over a range of nights.
  - Reviews: `Channels::Airbnb::Reviews::Index` (`GET /channels/airbnb/reviews`) and
    `Channels::BookingCom::Reviews::Index` (`GET /channels/booking/reviews`), with normalized Airbnb and Booking.com
    review extractors.
  - Webhooks: `Index`, `Update` and `Sync` through the property's `webhooks` settings, and `Verify` for the
    `X-Beds24-Webhook-Key` header.

[Unreleased]: https://github.com/YATATABI/beds24-client/compare/v0.1.0...main
[0.1.0]: https://github.com/YATATABI/beds24-client/releases/tag/v0.1.0
