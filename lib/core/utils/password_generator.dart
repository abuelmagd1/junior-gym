import 'dart:math';

/// Generates a strong random password for handing to an employee.
/// Uses a cryptographically secure generator and leaves out look-alike
/// characters (0/O, 1/l/I) so it survives being read out or retyped.
/// Always contains an upper-case letter, a lower-case letter, a digit and a
/// symbol, so it satisfies typical Supabase password requirements.
String generatePassword({int length = 12}) {
  const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  const lower = 'abcdefghijkmnopqrstuvwxyz';
  const digits = '23456789';
  const symbols = '!@#\$%&*?';
  const all = upper + lower + digits + symbols;

  final random = Random.secure();
  String pick(String chars) => chars[random.nextInt(chars.length)];

  final chars = <String>[
    pick(upper),
    pick(lower),
    pick(digits),
    pick(symbols),
    for (var i = 4; i < length; i++) pick(all),
  ]..shuffle(random);
  return chars.join();
}
