import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/domain/appearance/rules.dart';

void main() {
  test('sizes are ascending and include the default', () {
    expect(kReadingTextScales, contains(kDefaultReadingTextScale));
    expect([...kReadingTextScales]..sort(), kReadingTextScales);
  });

  test('normalizeReadingTextScale keeps known sizes only', () {
    expect(normalizeReadingTextScale(1.3), 1.3);
    expect(normalizeReadingTextScale(null), kDefaultReadingTextScale);
    expect(normalizeReadingTextScale(1.2), kDefaultReadingTextScale);
    expect(normalizeReadingTextScale(9), kDefaultReadingTextScale);
  });

  test('stepReadingTextScale moves by steps and stops at the ends', () {
    expect(stepReadingTextScale(1.0, 1), 1.15);
    expect(stepReadingTextScale(1.0, -1), 0.85);
    expect(stepReadingTextScale(1.0, 2), 1.3);
    expect(stepReadingTextScale(1.75, 1), 1.75);
    expect(stepReadingTextScale(0.85, -3), 0.85);
    // An unknown size counts as the default.
    expect(stepReadingTextScale(1.2, 1), 1.15);
  });
}
