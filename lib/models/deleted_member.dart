import 'enums.dart';

/// A member that was deleted (moved to the trash). Only a Super Junior can see
/// these, through the `list_deleted_members()` database function - the normal
/// member queries never return them.
class DeletedMember {
  final String id;
  final String fullName;
  final String whatsAppNumber;
  final Gender gender;
  final DateTime createdAt;
  final DateTime deletedAt;

  const DeletedMember({
    required this.id,
    required this.fullName,
    required this.whatsAppNumber,
    required this.gender,
    required this.createdAt,
    required this.deletedAt,
  });

  factory DeletedMember.fromRow(Map<String, dynamic> row) {
    return DeletedMember(
      id: row['id'] as String,
      fullName: row['full_name'] as String,
      whatsAppNumber: row['whatsapp_number'] as String,
      gender: row['gender'] == 'male' ? Gender.male : Gender.female,
      // timestamptz arrives as UTC; show it in the device's local time.
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      deletedAt: DateTime.parse(row['deleted_at'] as String).toLocal(),
    );
  }
}
