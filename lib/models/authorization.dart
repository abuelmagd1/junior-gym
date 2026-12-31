import 'enums.dart';

enum AppRole {
  superJunior,
  junior;

  static AppRole fromDb(String value) {
    switch (value) {
      case 'super_junior':
        return AppRole.superJunior;
      case 'junior':
        return AppRole.junior;
      default:
        throw ArgumentError('Unknown role from database: $value');
    }
  }
}

/// Centralized authorization — every screen asks THIS whether an action is
/// allowed, instead of scattering `if (role == 'junior')` across widgets.
/// This mirrors, on the client, exactly what the Supabase RLS policies
/// enforce server-side — the two must never diverge, but the client-side
/// check exists only to shape the UI; the database is the real boundary.
class Authorization {
  final AppRole role;
  const Authorization(this.role);

  bool get isSuperJunior => role == AppRole.superJunior;
  bool get isJunior => role == AppRole.junior;

  /// Genders this account is allowed to see/manage at all.
  List<Gender> get visibleGenders =>
      isSuperJunior ? Gender.values : const [Gender.female];

  bool canView(Gender gender) => isSuperJunior || gender == Gender.female;
  bool canCreate(Gender gender) => isSuperJunior || gender == Gender.female;
  bool canEdit(Gender gender) => isSuperJunior || gender == Gender.female;
  bool canDelete(Gender gender) => isSuperJunior; // only super_junior deletes

  /// A junior adding a member never sees a gender choice — it's fixed.
  Gender? get lockedGenderForCreation => isJunior ? Gender.female : null;

  bool get canManageUsers => isSuperJunior;

  /// Correct or remove a subscription record, see and restore deleted members.
  /// Super Junior only - enforced by SECURITY DEFINER functions in Postgres
  /// (migration 005); the subscriptions table itself stays append-only.
  bool get canManageSubscriptions => isSuperJunior;
  bool get canRestoreMembers => isSuperJunior;
  bool get canSeeAggregateMaleStats => isSuperJunior;
}


