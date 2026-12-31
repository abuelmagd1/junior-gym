/// Arabic-Indic (٠-٩) and Extended Arabic-Indic (۰-۹) digits
/// to plain ASCII digits; every other character is left untouched.
///
/// Used wherever the app must compare, store or display numbers
/// consistently: phone numbers typed on an Arabic keyboard, and dates that
/// the Arabic locale would otherwise print with Arabic-Indic numerals while
/// the rest of the app shows Western ones.
String toWesternDigits(String input) {
  final out = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      out.writeCharCode(0x30 + rune - 0x0660);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      out.writeCharCode(0x30 + rune - 0x06F0);
    } else {
      out.writeCharCode(rune);
    }
  }
  return out.toString();
}
