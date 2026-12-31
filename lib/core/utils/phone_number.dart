import '../../l10n/app_strings.dart';
import 'digits.dart';

/// The ONE place that decides what a valid WhatsApp number looks like and
/// how it is stored. A number typed the way people write it in Egypt
/// (`01001234567`) is accepted and stored with the country code
/// (`+201001234567`), so the person adding a member does not have to type
/// `+20` every time; numbers from other countries still start with `+`. Add Member, Edit Member, search and the duplicate check
/// all go through here (the same rule used to be copy-pasted into two forms,
/// and the database enforces the same shape with `members_whatsapp_check`:
/// starts with '+', 10 to 15 digits).
class PhoneNumber {
  PhoneNumber._();

  /// Country code assumed for numbers typed without one (Egypt).
  static const String defaultCountryCode = '20';

  /// Arabic-Indic (٠-٩) and Extended Arabic-Indic (۰-۹) digits to ASCII.
  /// An Arabic keyboard types these, and the old validator stripped them as
  /// "not a digit", so a correct number was rejected as too short.
  static String normalizeDigits(String input) => toWesternDigits(input);

  /// Digits only (ASCII), e.g. for comparing two numbers.
  static String digitsOf(String input) =>
      normalizeDigits(input).replaceAll(RegExp(r'[^0-9]'), '');

  /// The canonical stored form: '+' followed by digits only.
  ///
  /// - spaces, dashes and brackets are removed
  /// - a leading `00` becomes '+'
  /// - Egypt, with the trunk 0: `01001234567` -> `+201001234567`
  /// - Egypt, mobile without the 0: `1001234567` -> `+201001234567`
  /// - Egypt, country code typed without '+': `201001234567` -> `+201001234567`
  /// - Egypt: `+20` followed by a trunk `0` (`+2001001234567`) is never a real
  ///   number; the extra `0` is dropped, which is what made WhatsApp links for
  ///   those numbers fail.
  ///
  /// Anything else typed without '+' or '00' is NOT guessed (a Saudi number
  /// typed without its code must not silently be saved as an Egyptian one);
  /// it is returned cleaned but unchanged, so [validate] asks for the '+'.
  static String normalize(String input) {
    final typed = normalizeDigits(input.trim());
    final digitsOnly = typed.replaceAll(RegExp(r'[^0-9]'), '');
    final international = typed.startsWith('+') || typed.startsWith('00');

    if (!international) {
      final egyptian = _egyptianWithoutPlus(digitsOnly);
      if (egyptian != null) return '+$egyptian';
      return typed.replaceAll(RegExp(r'[\s\-().]'), '');
    }

    var digits = digitsOnly;
    if (typed.startsWith('00')) digits = digits.substring(2);
    if (digits.startsWith('200') && digits.length == 13) {
      digits = '20${digits.substring(3)}';
    }
    return '+$digits';
  }

  /// Digits WITH the country code for a number typed in a clearly Egyptian
  /// shape, or null when it is not one.
  static String? _egyptianWithoutPlus(String digits) {
    // 01001234567 (mobile) / 0223456789 (landline): the trunk 0 stands for +20.
    if (digits.startsWith('0') &&
        !digits.startsWith('00') &&
        digits.length >= 9 &&
        digits.length <= 11) {
      return '$defaultCountryCode${digits.substring(1)}';
    }
    // 1001234567: a mobile number written without the trunk 0.
    if (RegExp(r'^1[0125]\d{8}$').hasMatch(digits)) {
      return '$defaultCountryCode$digits';
    }
    // 201001234567: the country code typed without the '+'.
    if (RegExp(r'^201[0125]\d{8}$').hasMatch(digits)) return digits;
    return null;
  }

  /// The digits to look for when SEARCHING stored numbers, which all carry the
  /// country code: `0100...` as people say it must find `+20100...`.
  static String searchDigits(String input) {
    final typed = normalizeDigits(input.trim());
    final digits = typed.replaceAll(RegExp(r'[^0-9]'), '');
    if (typed.startsWith('00') && digits.length > 2) return digits.substring(2);
    if (!typed.startsWith('+') && digits.startsWith('0') && digits.length >= 2) {
      return '$defaultCountryCode${digits.substring(1)}';
    }
    return digits;
  }

  /// Form-field validator. Returns a localized message, or null when valid.
  static String? validate(String? value, AppStrings strings) {
    if (value == null || value.trim().isEmpty) return strings.whatsAppRequiredValidator;
    final normalized = normalize(value);
    if (!normalized.startsWith('+')) return strings.whatsAppCountryCodeValidator;
    final digits = normalized.substring(1).length;
    if (digits < 10 || digits > 15) return strings.whatsAppInvalidValidator;
    return null;
  }
}
