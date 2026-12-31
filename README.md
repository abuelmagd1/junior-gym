# Junior Gym

Subscription & membership management for a single gym, with two enforced
roles: `super_junior` (full access) and `junior` (female-only access).

## Setup

1. **Create a Supabase project**, then run `supabase/schema.sql` in the SQL
   editor, top to bottom, once. This creates `profiles`, `members`,
   `subscriptions`, every RLS policy, and the `create_subscription` /
   `soft_delete_member` RPCs.
2. **Create your first user** in Supabase Dashboard → Authentication → Users,
   then run:
   ```sql
   insert into public.profiles (id, full_name, role)
   values ('<that user''s auth uid>', 'Gym Owner', 'super_junior');
   ```
   Every other account (a Junior / Women's Captain) should be created the
   same way, with `role = 'junior'` — never by self-signup.
3. **Run the app** with your project's URL/anon key:
   ```
   flutter pub get
   dart run flutter_launcher_icons        # generates Android/iOS icons from the logo
   dart run flutter_native_splash:create  # generates the splash screen from the logo
   flutter run \
     --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
   ```
   The anon key is safe to ship client-side ONLY because every table it can
   reach is behind the RLS policies in `schema.sql` — it carries no
   privilege on its own.

## What changed since the last version (frontend-only, no roles)

See `AUDIT.md` for the full P0–P3 findings. In summary:
- **Real backend**: Supabase/Postgres replaces `InMemoryMemberService`.
  `SupabaseMemberService` implements the exact same `MemberService`
  contract, so no screen needed to change shape.
- **Authorization is enforced twice, on purpose**: `Authorization` (Dart)
  shapes the UI (hides the Men tab, locks gender to Female on Add Member for
  a junior, hides Renew for a gender the role can't edit) — but the actual
  boundary is the RLS policies in `schema.sql`. Every query and mutation is
  scoped there by `current_role()` and, for members/subscriptions, by
  gender. A manipulated client request is rejected by Postgres regardless of
  what the Flutter code does.
- **Search, Men/Women lists, and the dashboard all query the server scoped
  by role** — nothing fetches "everyone" and filters client-side anymore
  (AUDIT.md #2).
- **Renewal has an idempotency guard** (`expectedCurrentEndDate`) so a
  double-tap can't create two overlapping subscription periods, and
  duration math moved server-side into `create_subscription()` using real
  calendar-month arithmetic (handles Jan 31 → Feb 28/29 correctly).
- **Duplicate-name confirmation** on Add Member (not a hard block — same
  names are legitimate, but now surfaced).
- **Settings' expiring-soon threshold** now actually propagates everywhere
  (it's a `ChangeNotifier` shared by every screen), instead of only
  updating local slider state.
- **App icon and splash screen** are generated from your JUNIOR GYM logo
  (`assets/branding/`) via `flutter_launcher_icons` / `flutter_native_splash`
  — proportions preserved, no distortion, no generic Flutter icon.

## Security test checklist (§34) — how to verify

| # | Test | Expected | Where it's enforced |
|---|------|----------|---------------------|
| 1 | Super Junior logs in | Sees Men + Women tabs | `AppShell` shows both when `isSuperJunior` |
| 2 | Junior logs in | Sees Women only, no Men tab | `AppShell` omits the Men tab entirely |
| 3 | Junior searches a male member's name | No result | `subscriptions_select_scoped` / `members_select_scoped` RLS — the row is never returned |
| 4 | Junior opens a male member ID directly | Rejected | RLS `members_select_scoped`; app also has no route that fetches-by-raw-ID |
| 5 | Junior attempts to update a male record | Rejected | `members_update_scoped` USING clause |
| 6 | Junior attempts to renew a male subscription | Rejected | `subscriptions_insert_scoped` joins back to `members.gender` |
| 7 | Junior attempts to create a male member | Rejected | `members_insert_scoped` WITH CHECK; UI also hides the gender picker |
| 8 | Junior manipulates `gender` in a raw request | Rejected | Same WITH CHECK clause — it inspects the row being written, not client intent |
| 9 | Super Junior searches male + female | Both returned | No gender predicate added for `super_junior` in any policy |
| 10 | Logout Super Junior → login Junior | No male data visible, nothing cached | `AppShell` is rebuilt under `ValueKey(session.userId)` in `main.dart`, tearing down every widget's state; RLS re-scopes fresh queries regardless |

Run these against your actual Supabase project once you have two test users
(one of each role) — this table tells you what to check and why it should
hold, but it isn't a substitute for actually clicking through it once.

## Honest list of what's NOT done in this pass

- **Automated tests** (§43) — unit tests for `SubscriptionCalculator` date
  edge cases (leap years, month-end) and the RLS policies are the highest-
  value next addition; none exist yet.
- **In-app user management screen** (§33) — Super Junior currently
  provisions accounts via the Supabase dashboard/SQL, not from inside the
  app. The `profiles` RLS policies already support building this screen.
- **Arabic string tables / RTL locale switch** — layout and fonts are
  RTL-ready, but there's no `.arb` localization or in-app language toggle.
- **Skeleton loaders** — still spinner-based, not skeleton placeholders.
- Full architecture/folder map is unchanged from before — see the previous
  section of this file in git history, or ask and I'll regenerate it.

## What's new in this pass (per user request: "كلهم" — all four improvements)

1. **Edit Member** (`edit_member_screen.dart`) — name/phone editing, gated by
   the same `canEdit(gender)` rule as everywhere else. Gender itself is not
   editable (matches the business rule that gender never changes post-creation).
2. **Delete Member** — soft-delete wired into the UI for the first time
   (the backend RPC already existed). Confirmation dialog, `super_junior`-only
   via `canDelete`.
3. **Egyptian Arabic (مصري) as the default language**, with a real toggle to
   English in Settings, persisted across restarts (`shared_preferences`).
   Hand-rolled localization (`lib/l10n/`) rather than `flutter gen-l10n`
   codegen, since it needs to work without running the Flutter toolchain to
   generate code. RTL layout comes for free from Flutter's own Material
   localization delegates once the locale is Arabic — no manual mirroring
   needed anywhere in the app's own widget code.
4. **Small UX upgrades**: tiered urgency colors within "Expiring Soon"
   (today/tomorrow reads more alarming than "7 days left" even though both
   share one status), a "Recently Added" section on the dashboard, and
   search now matches on WhatsApp number as well as name.
5. **N+1 query fix** — `SupabaseMemberService` now fetches subscription
   history for a whole list of members in one query instead of one query
   per member.
6. **Unit tests** (`test/`) — date-math edge cases (leap years, month-end
   clamping, calendar-month arithmetic matched exactly against the SQL),
   status-derivation boundaries, and the `Authorization` permission matrix.
   Run with `flutter test`.

### Adding a new UI string going forward
Every user-facing string lives in `lib/l10n/app_strings.dart` (the
contract) with implementations in `app_strings_ar.dart` (Egyptian
colloquial — the default) and `app_strings_en.dart`. Add the getter to all
three files, then reference `AppStrings.of(context).yourKey` — never a bare
string literal in a widget — so the app can't quietly regress to
English-only in one corner.

## Statistics screen (super_junior only)

A new "Statistics" tab, modeled on the period-comparison pattern from a
reference lab-management dashboard, but built entirely from data that
actually exists in this app — no revenue/expenses, since Junior Gym has no
pricing data and the original brief explicitly excludes accounting features.

- Period selector (Today / Last 7 Days / This Month / Custom range) with
  automatic comparison to the previous equivalent period (delta badges).
- New Members and New/Renewed Subscriptions for the period, plus
  point-in-time Active/Expiring/Expired counts.
- Popular Durations — a ranked bar chart of which subscription length
  (1/3/6/12 months) was chosen most often in the period.
- Men vs Women breakdown of new members in the period.
- Searchable list of new members for the period, with CSV export
  (`share_plus` hands the file to the OS share sheet — save to Files, send
  via WhatsApp/email, etc., since there's no "download" concept on mobile).

New dependencies: `path_provider`, `share_plus` (for the CSV export).
