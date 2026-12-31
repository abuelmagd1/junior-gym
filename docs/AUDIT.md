# JUNIOR GYM — Audit Report (Phase 1)

Scope reviewed: the Flutter project as currently delivered (in-memory data,
no auth, no backend, no roles). This audit is honest about what does and
doesn't exist yet — most of §5–§12 in the brief (role isolation) cannot be
"audited for bugs" because there is currently no role system to have bugs in.
That itself is the headline P0 finding.

## P0 — Critical (block everything else)

1. **No authentication or authorization exists at all.**
   Every screen currently reads from `InMemoryMemberService`, which has no
   concept of a user, a role, or a gender scope. There is nothing today
   stopping "Junior" from seeing male data, because there is no Junior.
   → This is not a bug to patch; it's the reason a backend + RLS design is
   required before any role claim can be trusted. Addressed in Phase 2 below.

2. **All filtering the current code does is client-side.**
   `MembersListScreen` filters `members.where((m) => m.gender == widget.gender)`
   *after* fetching the full list. Once a real backend exists, this exact
   pattern — fetch everything, filter in Dart — would be the "Junior sees
   male data by manipulating the client" bug the brief specifically warns
   against. It works today only because there's no unauthorized role yet to
   exploit it. Must be replaced with server-scoped queries (RLS), not
   client-side `.where()`.

3. **No persistence.** `InMemoryMemberService` loses all data on app
   restart. Not a security bug, but a data-loss P0 for a "production"
   app — nothing entered survives a hot restart, let alone a real deploy.

## P1 — High

4. **Renewal has no guard against overlapping/duplicate periods.**
   `RenewSubscriptionScreen` defaults sensibly (day after current end date,
   or today if already expired), but nothing stops a double-tap on
   "Confirm Renewal" from appending two overlapping subscription records —
   there's no idempotency check or loading-state lock on the button beyond
   the spinner swap. A fast double-tap before the `Future` resolves can
   fire `renewSubscription` twice.

5. **`AddMemberScreen` has no duplicate-name protection.** The brief
   explicitly lists "two members have identical names" as an edge case to
   handle gracefully; today it silently allows it with no disambiguation
   anywhere in search/list results beyond showing the name twice.

6. **WhatsApp number validation is too weak.** Currently just "≥8 digits
   after stripping non-numerics." This will accept clearly invalid numbers
   (e.g. `00000000`) and doesn't validate country-code presence, which
   matters once `wa.me` links are actually opened.

## P2 — Medium

7. **No skeleton loaders** — `CircularProgressIndicator` only. Acceptable
   for now but the brief asks for skeletons on list screens specifically.

8. **Arabic/RTL is structurally ready (locale-aware date formatter, no
   hardcoded LTR assumptions in layout) but not actually implemented** —
   there are no `.arb` string tables and no `Directionality` override tied
   to a locale switch yet. Today the app is English-only.

9. **`SubscriptionCalculator.expiringSoonThresholdDays` is set once in
   `main.dart` and never actually reads the Settings screen's slider** —
   the Settings UI changes local state but doesn't feed back into the
   calculator instance. This is exactly the kind of "looks like it works,
   quietly doesn't persist" bug the brief asks to hunt for.

## P3 — Low

10. Empty-state copy is generic English only; no icon-generation/app-icon
    setup yet (using default Flutter icon) — addressed in this pass, see
    below.

---

## What this means for sequencing

Findings #1–#3 (P0) are the reason the brief's entire role/security section
(§5–§12) can't be meaningfully implemented as "fixes" — they require an
actual backend. So Phase 2 below builds the Supabase schema + RLS + auth +
repository layer first, since every P0 and most of the security test cases
in §34 depend on that existing. Findings #4, #9 are fixed in this pass
alongside the backend wiring since they touch the same files. Findings #5,
#6, #7, #8 are flagged as tracked next steps, not silently dropped —
see the bottom of the README update.
