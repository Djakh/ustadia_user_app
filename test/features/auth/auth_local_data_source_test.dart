import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ustadia_user_app/features/auth/data/datasources/auth_local_data_source.dart';

void main() {
  test('a password saved by an older build is deleted, the login is kept', () async {
    SharedPreferences.setMockInitialValues({
      AuthLocalDataSource.legacyPasswordKey: 'secret',
      AuthLocalDataSource.rememberMeKey: true,
      AuthLocalDataSource.lastPhoneKey: '901234567',
    });
    final prefs = await SharedPreferences.getInstance();

    final source = AuthLocalDataSource(prefs: prefs);
    await pumpEventQueue();

    expect(prefs.containsKey(AuthLocalDataSource.legacyPasswordKey), isFalse);
    expect(source.isRememberMeEnabled(), isTrue);
    expect(source.getLastPhone(), '901234567');
  });
}
