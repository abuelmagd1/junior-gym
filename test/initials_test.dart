import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/core/utils/initials.dart';

void main() {
  test('two words give first + last initial', () {
    expect(initialsOf('Ahmed Ali'), 'AA');
    expect(initialsOf('ahmed mohamed ali'), 'AA');
  });

  test('Arabic names', () {
    expect(initialsOf('أحمد علي'), 'أع');
  });

  test('single word', () {
    expect(initialsOf('Sara'), 'S');
  });

  test('blank or empty falls back to ?', () {
    expect(initialsOf(''), '?');
    expect(initialsOf('   '), '?');
  });

  test('a character outside the basic plane is never cut in half', () {
    final result = initialsOf('\u{1F600} Sam');
    // Two code points: the emoji and S. substring(0, 1) would have produced
    // a lone surrogate (an invalid string) for the first one.
    expect(result.runes.length, 2);
    expect(result.runes.first, 0x1F600);
  });
}
