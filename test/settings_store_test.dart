import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/core/utils/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('nothing saved: the default', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await SettingsStore.loadThresholdDays(), SettingsStore.defaultThresholdDays);
  });

  test('a saved value is restored (the slider used to reset to 7 on every launch)', () async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.saveThresholdDays(10);
    expect(await SettingsStore.loadThresholdDays(), 10);
  });

  test('out-of-range saved values are clamped', () async {
    SharedPreferences.setMockInitialValues({'expiring_soon_threshold_days': 99});
    expect(await SettingsStore.loadThresholdDays(), SettingsStore.maxThresholdDays);

    SharedPreferences.setMockInitialValues({'expiring_soon_threshold_days': 0});
    expect(await SettingsStore.loadThresholdDays(), SettingsStore.minThresholdDays);
  });

  test('saving clamps too', () async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.saveThresholdDays(500);
    expect(await SettingsStore.loadThresholdDays(), SettingsStore.maxThresholdDays);
  });
}
