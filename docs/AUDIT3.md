# JUNIOR GYM — Audit Pass 3 (file-by-file code review)

This pass, per the request, did not simulate load or stress-test — it read
the actual source files end to end and traced logic across them. Every
finding below is anchored to a specific file/line and was verified by
reading the code, not assumed.

## Found and fixed

### 1. Preview date ≠ saved date (models/subscription.dart)

The "Ends on" preview shown in Add Member and the "New: ... → ..." summary
in Renew were computed by a *different* formula than the one that actually
gets persisted. `create_subscription()` in `schema.sql` computes
`start_date + N months − 1 day` (so "1 Month" from Jan 1 ends Jan 31). The
Dart-side preview computed `start_date + N months` with no subtraction (so
it showed Feb 1). The admin would see one date on screen and a different
one land in the database — exactly the "Screen A says X, Screen B says Y"
contradiction this review explicitly targets.

**Fix**: `Subscription.create()` now subtracts the same day, verified
against the SQL for the Jan-31-into-February and leap-year cases. Documented
in the code that the two must be changed together if either ever changes.

### 2. WhatsApp links built with a leading `+` (services/whatsapp_service.dart)

Every stored number is required to start with `+` (Add Member's own
validator enforces it), but `wa.me` links must be digits-only per
WhatsApp's click-to-chat spec. The old regex kept `+` as an allowed
character, producing `https://wa.me/+201...` — malformed, and some
WhatsApp clients fail to resolve it. Fixed to strip all non-digits.

### 3. Disabled account could still log in and see a confusing empty app (services/auth_service.dart)

`profiles_select_own` (the RLS policy letting a user read their own
profile row) is not gated on `disabled` — only `current_role()` is, and
that function is what every *other* table's policy calls. So a disabled
account's login would succeed, `_loadSession` would happily read the row
and build a normal `AppSession`, and the person would land on a full
Home/Men/Women shell where every single list was mysteriously empty (RLS
silently rejecting every query underneath). Fixed by checking `disabled`
explicitly in `_loadSession`, throwing a dedicated
`AccountDisabledException`, and signing the Supabase session back out
immediately — both on fresh sign-in and when resuming a previously-valid
session (`currentSession()`) in case an account was disabled between app
launches. `LoginScreen` now shows "This account has been disabled" instead
of the misleading generic error.

### 4. Self-disable/self-demote dialogs promised a sign-out that never happened (features/settings/manage_users_screen.dart)

The confirmation dialogs said "You'll be signed out" but the code only
called `_refresh()` — the super_junior would keep operating on a stale
session. Combined with the earlier limitation that `Authorization` doesn't
hot-update mid-session, this meant a self-demotion looked like nothing
happened at all in the UI, while underneath every RLS-backed query would
start silently failing. Fixed: `ManageUsersScreen` now takes an `onLogout`
callback and actually calls it for both self-disable and self-demotion,
matching what the dialog already promised.

### 5. Error message showed "Bad state: ..." verbatim (services/user_management_service.dart)

`createUser()` threw a plain `StateError`, and the calling code tried to
clean up the display text with `.replaceFirst('StateError: ', '')` — but
`StateError.toString()` actually produces `"Bad state: ..."`, not
`"StateError: ..."`, so the strip did nothing and the raw prefix leaked
into the UI. Fixed by introducing a dedicated `UserManagementException`
(same pattern as the existing `DuplicateRenewalException`) whose
`toString()` is already UI-safe, removing the string-surgery entirely.

### 6. Two real memory leaks — controllers never disposed

- `LoginScreen` created two `TextEditingController`s with no `dispose()`
  override at all.
- `ManageUsersScreen`'s `_AddUserSheet` (a modal bottom sheet, opened fresh
  every time "Add User" is tapped) created three controllers with no
  `dispose()` either — meaning every single open/cancel cycle of that
  sheet leaked three controllers permanently, not just once at app start.

Both fixed with proper `dispose()` overrides.

### 7. Infinite loading spinner if the initial session check fails (main.dart)

`_authService.currentSession().then(...)` had no error handling. If that
call throws — no internet on launch, a transient Supabase error, a stale
token — the `.then()` callback never runs, `_checkingSession` stays `true`
forever, and the person is stuck on a bare spinner with no path forward
and no explanation. Added a `.catchError()` that falls through to the
login screen instead, where a genuine connectivity problem will surface
clearly when they actually try to sign in.

## Reviewed and confirmed already correct

- `N+1` history fetch in `SupabaseMemberService` — inefficient at scale
  (already flagged in AUDIT2.md as a tracked limitation, not re-litigated
  here) but logically correct.
- `Member.currentSubscription` relies on `subscriptionHistory` being
  ordered oldest→newest — verified this invariant is actually upheld by
  `_historyFor`'s `.order('start_date', ascending: true)` and never
  violated elsewhere.
- `_client.auth.currentUser!.id` in `addMember` — a null-check that could
  throw if a session expired at exactly that moment. Not a crash (it's
  still caught by the caller's generic `catch`), but replaced with an
  explicit check and a clear `StateError` message rather than relying on
  an unrelated generic catch to paper over it.
- Every `setState`-after-`await` in `AddMemberScreen`, `RenewSubscriptionScreen`,
  `ManageUsersScreen` is still correctly guarded by `mounted` checks —
  re-verified after this pass's edits didn't disturb that.
- Role/gender authorization on every list, search, and mutation path —
  re-traced against `supabase/schema.sql` once more; still consistent, no
  new bypass found.

## Still-open, tracked items (unchanged from AUDIT2.md)

No automated tests, no offline write queue, `Authorization` not hot-reactive
mid-session (now partially mitigated by forcing logout on self-changes,
per finding #4 above, but a *different* super_junior changing *someone
else's* role still requires that other person to log out manually to see
new access — this is inherent to not having a realtime session-role push,
and is a reasonable scope boundary for this app's size), and the N+1 query
pattern at large member counts.
