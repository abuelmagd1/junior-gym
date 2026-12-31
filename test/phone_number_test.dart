import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/core/utils/phone_number.dart';
import 'package:junior_gym/l10n/app_strings_en.dart';

void main() {
  final strings = AppStringsEn();

  group('normalizeDigits', () {
    test('converts Arabic-Indic digits', () {
      expect(PhoneNumber.normalizeDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    });

    test('converts Extended Arabic-Indic (Persian) digits', () {
      expect(PhoneNumber.normalizeDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    });

    test('leaves everything else alone', () {
      expect(PhoneNumber.normalizeDigits('+20 abc'), '+20 abc');
    });
  });

  group('normalize', () {
    test('strips spaces, dashes and brackets', () {
      expect(PhoneNumber.normalize('+20 (100) 123-4567'), '+201001234567');
    });

    test('accepts Arabic digits typed on an Arabic keyboard', () {
      expect(PhoneNumber.normalize('+٢٠١٠٠١٢٣٤٥٦٧'), '+201001234567');
    });

    test('turns a leading 00 into +', () {
      expect(PhoneNumber.normalize('00201001234567'), '+201001234567');
    });

    test('drops the invalid trunk 0 after the Egypt country code', () {
      expect(PhoneNumber.normalize('+2001001234567'), '+201001234567');
    });

    test('leaves a correct Egyptian number unchanged', () {
      expect(PhoneNumber.normalize('+201001234567'), '+201001234567');
    });

    test('does not touch other countries whose numbers merely start with 200', () {
      // 12 digits: not the 13-digit "+20 0..." mistake.
      expect(PhoneNumber.normalize('+200123456789'), '+200123456789');
    });

    test('a number from another country typed without + is not guessed', () {
      // Must never be silently saved as an Egyptian number.
      expect(PhoneNumber.normalize('966501234567').startsWith('+'), isFalse);
    });

    group('Egyptian numbers typed without the country code', () {
      test('with the trunk 0', () {
        expect(PhoneNumber.normalize('01001234567'), '+201001234567');
      });

      test('with spaces and dashes', () {
        expect(PhoneNumber.normalize('010 0123-4567'), '+201001234567');
      });

      test('with Arabic digits', () {
        expect(PhoneNumber.normalize('٠١٠٠١٢٣٤٥٦٧'), '+201001234567');
      });

      test('a mobile number written without the 0', () {
        expect(PhoneNumber.normalize('1001234567'), '+201001234567');
      });

      test('the country code typed without +', () {
        expect(PhoneNumber.normalize('201001234567'), '+201001234567');
      });

      test('every Egyptian mobile prefix (10, 11, 12, 15)', () {
        for (final p in ['010', '011', '012', '015']) {
          expect(PhoneNumber.normalize('${p}12345678'), '+20${p.substring(1)}12345678');
        }
      });

      test('a landline with the trunk 0', () {
        expect(PhoneNumber.normalize('0223456789'), '+20223456789');
      });
    });
  });

  group('searchDigits', () {
    test('a number typed locally finds the stored international number', () {
      expect(PhoneNumber.searchDigits('01001234567'), '201001234567');
      expect(PhoneNumber.searchDigits('010 0123'), '20100123');
    });

    test('international input is just its digits', () {
      expect(PhoneNumber.searchDigits('+20 100 123'), '20100123');
      expect(PhoneNumber.searchDigits('0020100123'), '20100123');
    });

    test('the stored number really contains the search digits', () {
      final stored = PhoneNumber.digitsOf('+201001234567');
      expect(stored.contains(PhoneNumber.searchDigits('01001234567')), isTrue);
      expect(stored.contains(PhoneNumber.searchDigits('0100')), isTrue);
    });
  });

  group('digitsOf', () {
    test('compares numbers regardless of formatting', () {
      expect(PhoneNumber.digitsOf('+20 100 123 4567'), PhoneNumber.digitsOf('+٢٠١٠٠١٢٣٤٥٦٧'));
    });
  });

  group('validate', () {
    test('required', () {
      expect(PhoneNumber.validate('', strings), strings.whatsAppRequiredValidator);
      expect(PhoneNumber.validate('   ', strings), strings.whatsAppRequiredValidator);
      expect(PhoneNumber.validate(null, strings), strings.whatsAppRequiredValidator);
    });

    test('country code is required only for numbers that are not Egyptian', () {
      expect(PhoneNumber.validate('966501234567', strings), strings.whatsAppCountryCodeValidator);
      expect(PhoneNumber.validate('5551234', strings), strings.whatsAppCountryCodeValidator);
    });

    test('an Egyptian number without the country code is valid', () {
      expect(PhoneNumber.validate('01001234567', strings), isNull);
      expect(PhoneNumber.validate('٠١٠٠١٢٣٤٥٦٧', strings), isNull);
      expect(PhoneNumber.validate('1001234567', strings), isNull);
    });

    test('too-short local numbers are rejected', () {
      expect(PhoneNumber.validate('0100', strings), isNotNull);
      expect(PhoneNumber.validate('0100123', strings), isNotNull);
    });

    test('too short and too long', () {
      expect(PhoneNumber.validate('+2010', strings), strings.whatsAppInvalidValidator);
      expect(PhoneNumber.validate('+1234567890123456', strings), strings.whatsAppInvalidValidator);
    });

    test('letters are not digits', () {
      expect(PhoneNumber.validate('+20abcdefghij', strings), strings.whatsAppInvalidValidator);
    });

    test('valid numbers pass, including Arabic digits and the extra trunk 0', () {
      expect(PhoneNumber.validate('+201001234567', strings), isNull);
      expect(PhoneNumber.validate('+٢٠١٠٠١٢٣٤٥٦٧', strings), isNull);
      expect(PhoneNumber.validate('+2001001234567', strings), isNull);
      expect(PhoneNumber.validate('+20 100 123 4567', strings), isNull);
    });
  });
}
