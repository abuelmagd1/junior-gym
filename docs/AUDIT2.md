# JUNIOR GYM — Audit Pass 2

## Honest scope statement first

The request asked for exhaustive testing under load, concurrent users,
flaky networks, and device-farm-style device coverage. That kind of testing
needs a running Flutter SDK, a live Supabase project with real traffic, and
physical devices — none of which exist in the environment I write this
code in. What follows is a genuine static/logical review of the actual
source files as they exist right now, not a simulated pretense of running
a QA suite that didn't run. Claims below are only made about things I could
actually trace through the code.

## Found and fixed this pass

### P0 — "member added but doesn't appear" (exactly the bug class named in the brief's §3)

**Root cause**: `AppShell` renders `MembersListScreen` (Men/Women),
`SearchScreen`, and (indirectly) `ExpiringScreen`/`ExpiredScreen` inside an
`IndexedStack`. Flutter keeps their `State` alive across tab switches —
each screen's `initState` fetched data exactly once, at first mount, and
never again. Adding a member via Home's FAB and switching to the Women tab
showed the member list from app launch, not the new member. Same for a
renewal made from Member Details while the Women tab underneath was
already showing that member from a stale fetch.

**Fix**: `lib/core/utils/data_refresh_bus.dart` — one shared
`ChangeNotifier` (`DataRefreshBus`). Every screen that shows a list now
subscribes to it in `initState` and re-fetches when it fires; every
mutation (`AddMemberScreen._save`, `RenewSubscriptionScreen._confirm`)
calls `dataBus.bump()` once the write actually succeeds against Supabase —
not optimistically before that. `SearchScreen` re-runs whichever query is
currently active rather than blindly refetching, so a search someone is
mid-typing isn't disrupted.

Also added pull-to-refresh to `MembersListScreen`, `ExpiringScreen`, and
`ExpiredScreen` (previously only Home had it) for the manual case, and
made their empty states scrollable so pull-to-refresh works even with zero
results.

### P1 — double-submission window on Add Member

**Root cause**: `_save()` in `AddMemberScreen` ran the duplicate-name
lookup (`await searchMembers(...)`) *before* setting `_saving = true`.
`PrimaryButton` only disables while `_saving` is true, so a fast double-tap
during that lookup could fire `_save()` twice concurrently, each passing
its own duplicate check and both proceeding to insert — the literal
"double-tap creates duplicate data" example from §3.

**Fix**: `_saving` is set immediately on entry (with a `if (_saving) return`
guard for genuine re-entrancy), released only while the confirmation dialog
is actually open (so the user isn't stuck looking at a spinner while
deciding), and re-armed before the actual insert.

## Reviewed and found already correct (no change needed)

- **Renewal double-tap**: already guarded from the first backend pass
  (`expectedCurrentEndDate` idempotency check + `_saving` set before any
  await) — verified this remains intact after the changes above.
- **Stale-response race in Search**: already guarded (`if (!mounted ||
  value != _controller.text) return;`) — a fast type-delete-retype sequence
  can't have an old response overwrite a newer one.
- **Logout / cross-account state leakage**: `AppShell` is rebuilt under
  `ValueKey(session.userId)` on every login, tearing down every screen's
  `State` (and therefore every cached `Future`) between sessions. Verified
  this still holds with the new `DataRefreshBus` — the bus itself carries
  no user data, only a version counter, so leaving it alive across a
  logout/login carries no leakage risk.
- **Widget-disposed-during-request**: every async callback that touches
  `setState` after an `await` is guarded by `if (!mounted) return;` —
  checked this holds across `AddMemberScreen`, `RenewSubscriptionScreen`,
  `LoginScreen`, `ManageUsersScreen`'s add-user sheet.
- **Role/permission checks are not UI-only**: re-verified against
  `supabase/schema.sql` — every list/search/mutation path is scoped by RLS
  independent of what the Flutter `Authorization` class decides; the Dart
  side is presentation only, consistent with §15 of this brief and the
  original security requirements.
- **Date/duration math**: `create_subscription()` uses Postgres interval
  arithmetic (`start_date + 'N months' - 1 day`), which correctly handles
  Jan 31 + 1 month, leap-year February, and all four supported durations —
  this was already centralized server-side from the earlier backend pass,
  not duplicated in Dart.

## Known limitations not addressed in this pass (tracked, not silently dropped)

- **No automated test suite** — the fixes above are argued from reading
  the code, not from a passing test run. Unit tests for
  `SubscriptionCalculator` date edges and an integration test for the
  add-member double-tap scenario would be the highest-value next addition.
- **No offline/flaky-network handling** — Supabase calls that fail (no
  internet, timeout) surface a generic error SnackBar, but there's no
  retry queue or optimistic local cache; a write made while briefly offline
  simply fails and must be retried by hand.
- **A super_junior's own `Authorization` doesn't hot-update if another
  admin changes their role while they're logged in** — the role is read
  once at sign-in. Not a security hole (every RLS check re-derives the role
  live from `current_role()` on the server for every request), but the
  Flutter UI (which tab shows, which buttons render) could show stale
  affordances until next login. Worth fixing if multi-admin, same-session
  role changes become a real workflow.
- **List screens still fetch each member's full subscription history
  individually** (`SupabaseMemberService._historyFor` is called once per
  row) — fine at current scale, but with hundreds/thousands of members this
  is an N+1 query pattern that should become a single joined query before
  that scale is reached.
