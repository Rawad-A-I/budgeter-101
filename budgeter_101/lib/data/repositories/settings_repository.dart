import '../database/app_database.dart';
import '../../core/constants.dart';
import '../../core/currency.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const keyOnboardingComplete = 'onboarding_complete';
  static const keyDefaultAccountId = 'default_account_id';
  static const keyThemeMode = 'theme_mode';
  static const keyPinEnabled = 'pin_enabled';
  static const keyBiometricEnabled = 'biometric_enabled';
  static const keyBaseCurrency = 'base_currency';

  Future<bool> isOnboardingComplete() =>
      _db.settingsDao.getBoolSetting(keyOnboardingComplete);

  Future<void> setOnboardingComplete(bool value) =>
      _db.settingsDao.setBoolSetting(keyOnboardingComplete, value);

  Stream<String?> watchThemeMode() =>
      _db.settingsDao.watchSetting(keyThemeMode);

  Future<String> getThemeMode() async =>
      await _db.settingsDao.getSetting(keyThemeMode) ?? 'system';

  Future<void> setThemeMode(ThemeModeSetting mode) =>
      _db.settingsDao.setSetting(keyThemeMode, mode.name);

  Future<int?> getDefaultAccountId() async {
    final v = await _db.settingsDao.getSetting(keyDefaultAccountId);
    if (v == null || v.isEmpty) return null;
    return int.tryParse(v);
  }

  Future<void> setDefaultAccountId(int? id) async {
    if (id == null) {
      await _db.settingsDao.deleteSetting(keyDefaultAccountId);
      return;
    }
    await _db.settingsDao.setSetting(keyDefaultAccountId, id.toString());
  }

  Stream<String?> watchDefaultAccountId() =>
      _db.settingsDao.watchSetting(keyDefaultAccountId);

  Future<bool> isPinEnabled() =>
      _db.settingsDao.getBoolSetting(keyPinEnabled);

  Future<void> setPinEnabled(bool value) =>
      _db.settingsDao.setBoolSetting(keyPinEnabled, value);

  Future<bool> isBiometricEnabled() =>
      _db.settingsDao.getBoolSetting(keyBiometricEnabled);

  Future<void> setBiometricEnabled(bool value) =>
      _db.settingsDao.setBoolSetting(keyBiometricEnabled, value);

  Future<String> getBaseCurrency() async =>
      await _db.settingsDao.getSetting(keyBaseCurrency) ?? Currencies.defaultCode;

  Stream<String> watchBaseCurrency() =>
      _db.settingsDao.watchSetting(keyBaseCurrency).map(
            (v) => (v == null || v.isEmpty) ? Currencies.defaultCode : v,
          );

  Future<void> setBaseCurrency(String code) =>
      _db.settingsDao.setSetting(keyBaseCurrency, code.toUpperCase());
}
