import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/models/authorization.dart';
import 'package:junior_gym/models/deleted_member.dart';
import 'package:junior_gym/models/enums.dart';

void main() {
  group('DeletedMember.fromRow', () {
    final row = {
      'id': 'abc',
      'full_name': 'Sara Ali',
      'whatsapp_number': '+201001234567',
      'gender': 'female',
      'created_at': '2026-03-01T10:00:00+00:00',
      'deleted_at': '2026-09-30T22:30:00+00:00',
    };

    test('maps every column', () {
      final m = DeletedMember.fromRow(row);
      expect(m.id, 'abc');
      expect(m.fullName, 'Sara Ali');
      expect(m.whatsAppNumber, '+201001234567');
      expect(m.gender, Gender.female);
    });

    test('male gender', () {
      expect(DeletedMember.fromRow({...row, 'gender': 'male'}).gender, Gender.male);
    });

    test('timestamps are the same moment, expressed in local time', () {
      final m = DeletedMember.fromRow(row);
      expect(m.deletedAt.isUtc, isFalse);
      expect(m.deletedAt.toUtc(), DateTime.utc(2026, 9, 30, 22, 30));
      expect(m.createdAt.toUtc(), DateTime.utc(2026, 3, 1, 10));
    });
  });

  group('Authorization: subscription and trash management', () {
    test('only a super_junior can correct subscriptions and restore members', () {
      const superJunior = Authorization(AppRole.superJunior);
      const junior = Authorization(AppRole.junior);

      expect(superJunior.canManageSubscriptions, isTrue);
      expect(superJunior.canRestoreMembers, isTrue);
      expect(junior.canManageSubscriptions, isFalse);
      expect(junior.canRestoreMembers, isFalse);
    });
  });
}
