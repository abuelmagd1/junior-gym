import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/models/authorization.dart';
import 'package:junior_gym/models/enums.dart';

void main() {
  group('AppRole.fromDb', () {
    test('parses both known role strings', () {
      expect(AppRole.fromDb('super_junior'), AppRole.superJunior);
      expect(AppRole.fromDb('junior'), AppRole.junior);
    });

    test('rejects anything else rather than silently defaulting', () {
      expect(() => AppRole.fromDb('admin'), throwsArgumentError);
    });
  });

  group('Authorization — super_junior', () {
    const auth = Authorization(AppRole.superJunior);

    test('can view, create, and edit both genders', () {
      expect(auth.canView(Gender.male), isTrue);
      expect(auth.canView(Gender.female), isTrue);
      expect(auth.canCreate(Gender.male), isTrue);
      expect(auth.canEdit(Gender.male), isTrue);
    });

    test('can delete and manage users', () {
      expect(auth.canDelete(Gender.male), isTrue);
      expect(auth.canManageUsers, isTrue);
    });

    test('has no locked gender when creating a member', () {
      expect(auth.lockedGenderForCreation, isNull);
    });

    test('visibleGenders includes both', () {
      expect(auth.visibleGenders, containsAll([Gender.male, Gender.female]));
    });
  });

  group('Authorization — junior', () {
    const auth = Authorization(AppRole.junior);

    test('can view/create/edit female only', () {
      expect(auth.canView(Gender.female), isTrue);
      expect(auth.canView(Gender.male), isFalse);
      expect(auth.canCreate(Gender.female), isTrue);
      expect(auth.canCreate(Gender.male), isFalse);
      expect(auth.canEdit(Gender.female), isTrue);
      expect(auth.canEdit(Gender.male), isFalse);
    });

    test('can never delete, regardless of gender', () {
      expect(auth.canDelete(Gender.female), isFalse);
      expect(auth.canDelete(Gender.male), isFalse);
    });

    test('cannot manage users', () {
      expect(auth.canManageUsers, isFalse);
    });

    test('gender is locked to female when creating a member', () {
      expect(auth.lockedGenderForCreation, Gender.female);
    });

    test('visibleGenders is female-only', () {
      expect(auth.visibleGenders, [Gender.female]);
    });
  });
}
