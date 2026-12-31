/// Up to two initials for an avatar: first letter of the first and last word.
///
/// Works on Unicode code points (runes), not UTF-16 units, so a name that
/// starts with an emoji or another character outside the basic plane can't
/// be cut in half into an invalid string. Arabic has no letter case, so
/// there is nothing to upper-case there.
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  String first(String s) => String.fromCharCode(s.runes.first);
  if (parts.length == 1) return first(parts.first).toUpperCase();
  return (first(parts.first) + first(parts.last)).toUpperCase();
}
