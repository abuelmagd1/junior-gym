import 'authorization.dart';

class ManagedUser {
  final String id;
  final String fullName;
  final String email;
  final AppRole role;
  final bool disabled;
  final DateTime createdAt;

  const ManagedUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.disabled,
    required this.createdAt,
  });
}
