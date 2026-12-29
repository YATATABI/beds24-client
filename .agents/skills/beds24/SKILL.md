---
name: beds24
description: "Beds24 API V2 behaviour that the code does not show. Load before adding or changing a Beds24 endpoint, token or credit handling, webhooks, before a live Beds24 call, and before recording a Beds24 cassette."
---

# Beds24

Beds24 is a channel manager: properties, room types, bookings, guest messages and channel reviews come from it, and
the host writes bookings, payments and replies back. Each operation's comment records the quirk of its own endpoint;
this file holds what sits above a single operation.

## Sources

- The OpenAPI file is the reference: `https://beds24.com/api/v2/apiV2.yaml` (Swagger UI at
  `https://beds24.com/api/v2/`). It declares only 200, 201 and 400, has no response examples and no scopes per
  endpoint.
- The wiki explains behaviour: `https://wiki.beds24.com/index.php/API_V2.0` (FAQ, limits, scopes), the pages in
  `Category:API_V2` (integration guides, changelog, `apiSourceId` table) and `Category:Webhooks`.
- Where the two disagree, prefer observed behaviour from contract cassettes. Known cases: the calendar parameter is `includeOverride`,
  the message source is `internalNote`, and the live credit headers follow the wiki (`X-Five-Min-Limit-Remaining`,
  `X-Five-Min-Limit-Resets-In`, `X-Request-Cost`) rather than the OpenAPI file's `X-FiveMinCreditLimit*`.
- Repeated query keys (`id=1&id=2`, `status=confirmed&status=cancelled`) are confirmed live.
- Timestamps Beds24 returns (`bookingTime`, `modifiedTime`, `createTime`, `token.created`) are ISO 8601 UTC with `Z`.
- Beds24 has **no sandbox**. Check existing contract cassettes first. Obtain approval for live calls, including
  credit-consuming GETs. Restrict writes to a designated test property and confirm the intended change.
- The README's "Unverified behaviour" list tracks gaps. A GET can confirm a response shape, not a write's
  effects. Remove a gap only after observing the relevant behaviour; record it in the operation's comment
  or here for cross-endpoint rules.

## Tokens and scopes

- An invite code carries the scopes and cannot be changed: a missing scope means a new code and a new refresh token.
  Scopes are `read:`, `write:` or `all:` plus `bookings`, `bookings-personal` (guest details, messages),
  `bookings-financial` (invoice items), `inventory`, `properties`, `accounts`, `channels`. `DELETE /bookings` works with
  `write:bookings` (confirmed live), though the docs also mention `all:`.
- A missing scope answers like a dead token (401 "Token not valid"), and a field outside the scope is simply absent.
  `AccessTokens::Show` lists the scopes Beds24 holds; check it before debugging a 401 or a missing field.
- An invite code can be bound to IPs; calls from elsewhere fail with Beds24 code 1000.
- Linked properties and sub-accounts are invisible unless the code was made with "Allow linked properties".
- `AccessTokens::Upsert.new.call(force: true)` attempts a mint for a refresh-token slot. A throttled or failed
  mint can still return the stored token. Evict a revoked token from the host store rather than treating
  `Success` as proof of rotation. A long life token is returned as configured even with `force: true`.

## Credits

- 100 credits per 5 minutes per **account**, shared by every token of that account; a sub-account has its own.
  A request's price depends on its weight and is only known from `X-Request-Cost` afterwards (`1`, `1.1`, `1.3` — decimal
  floats, as is `X-Five-Min-Limit-Remaining`; `X-Five-Min-Limit-Resets-In` is integer seconds; no limit header is sent,
  and `GET /authentication/details` sends no credit headers). Minting costs too.
- Beds24's own advice: follow changes through webhooks, fetch many ids in one GET, batch writes into one POST
  (up to 10,000 items, about 1 MB), and read a calendar about every 6 hours. A new polling loop needs a credit budget.
- `write` sends one item per POST. A 201 with `success: false` raises `ApiError` even if Beds24 saved a
  booking but refused a nested item. Check `partially_applied?` and reconcile what was saved before retrying.
  A batch operation must report each item's result; valid items can succeed despite other refusals.

## Bookings

- `status` is `confirmed`, `request`, `new`, `cancelled`, `black` or `inquiry`. `black` is a blocked period.
  `subStatus`, `reference`, `apiReference`, `channel` and `bookingTime` are read-only.
- `GET /bookings` hides cancelled bookings and past ones by default. Looking up by `id` returns past bookings without
  a date filter (confirmed live). `arrivalFrom`/`arrivalTo` and `departureFrom`/`departureTo` are inclusive;
  `modifiedFrom`/`modifiedTo` and `bookingTimeFrom`/`bookingTimeTo` are interpreted in UTC and also match past bookings.
  `filter` (`arrivals`, `departures`, `new`, `current`) counts days in the property's time zone.
- Write results (confirmed live): a create returns `new` with `id` plus non-default fields set (and `info`); an update
  returns `modified` with only the changed fields (no `id`) and `new` for newly created nested items (`infoItems`,
  `invoiceItems`). Refused items return HTTP 201 with `success: false` and `errors: [{ action:, field:, message: }]`.
- Adding a payment via `POST /bookings` (`invoiceItems`) works with `write:bookings` even without `write:bookings-financial`,
  setting `lineTotal` negative for a positive `amount`; without `read:bookings-financial`, `price` and `invoiceItems` are
  silently omitted on `GET /bookings`.
- A group is the bookings sharing a `masterId`: set it to join, `null` to leave, and `actions.makeGroup` on bookings
  created together.
- Changing `status`, `arrival`, `departure`, `roomId`, `unitId` or `roomQty` through the API fires webhooks only with
  `actions.allowWebhooks`; other fields never do.
- `/channels/booking` reports a no-show, an invalid card or a cancellation request to Booking.com. `/channels/stripe`
  charges, refunds and captures cards. `DELETE /bookings` deletes for good. None is wrapped: call
  `Beds24.do_request` for a one-off.

## Messages

- Sending works for channel bookings only; a direct booking refuses the message.
- `POST /bookings/messages` also marks one message read (`{ id:, read: true }`), and `PATCH /bookings/messages` marks
  a whole selection read. Its id parameter is `messageId`, not `id`.

## Properties and inventory

- A property update that touches room-level settings must carry the property `id`; without it Beds24 may report
  success and change nothing.
- The calendar, availability and offers endpoints return nothing for a room without prices.
- `POST /inventory/rooms/calendar` sets `numAvail`, prices, stay limits and `override` per date range; `null` clears
  a value. Channels pick a change up with the next update, within 24 hours at worst.
- Endpoints marked Alpha or Beta in the OpenAPI file can change shape: `/bookings/invoices`, `/accounts`,
  `/channels/*`, `/properties`. `/properties/rooms` and `DELETE /properties` are "Coming soon" and do not work.

## Webhooks

- Scope `Webhooks::Sync` to known property IDs. Both `nil` and `[]` omit the `id` query filter. The default
  version includes personal data; select `twoNoPersonalData` when the receiver does not need it. Redact
  `customHeader` from cassettes; the token filters do not cover that field.

- The booking webhook is per property: Settings > Properties > Access in the control panel, or the property's
  `webhooks` object (`{ version, url, additionalData, customHeader }` on `GET /properties`, writable via
  `POST /properties` — confirmed live). Version `one` is a GET with URL template variables; the `two…` versions POST
  `{ timeStamp, booking, infoItems, invoiceItems, messages, retries }`. There is no separate message webhook.
- The inventory webhook (`{ roomId, propId, ownerId, action: "SYNC_ROOM" }`, ids as strings) is set under
  Settings > Marketplace > Webhooks only. It fires on booking, availability and price changes, not on stay limits,
  and retries for 30 minutes until it gets a 2xx.
