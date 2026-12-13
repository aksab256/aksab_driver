import 'package:flutter_test/flutter_test.dart';
import 'package:aksab_driver/screens/login_screen.dart';

void main() {
  test('driver test numbers accept single digits 1-6 in any dial form', () {
    for (final phone in [
      '01099900011',
      '01099900022',
      '01099900033',
      '01099900044',
      '01099900055',
      '01099900066',
      '201099900011',
      '+201099900022',
      '00201099900033',
      '201099900055',
      '+201099900066',
    ]) {
      for (final c in ['1', '2', '3', '4', '5', '6']) {
        expect(LoginScreen.isOtpSubmittable(phone, c), isTrue,
            reason: 'phone $phone code $c must reach the server');
      }
    }
  });

  test('driver test numbers reject 0, 7, multi-digit and blank codes', () {
    for (final bad in ['0', '7', '00', '12', '123456', '', '   ']) {
      expect(LoginScreen.isOtpSubmittable('01099900011', bad), isFalse,
          reason: 'code "$bad" must not be submitted');
      expect(LoginScreen.isOtpSubmittable('01099900055', bad), isFalse,
          reason: 'pickup code "$bad" must not be submitted');
      expect(LoginScreen.isOtpSubmittable('01099900066', bad), isFalse,
          reason: 'jumbo code "$bad" must not be submitted');
    }
  });

  test('ordinary users keep the 6-digit minimum', () {
    expect(LoginScreen.isOtpSubmittable('01012345678', '1'), isFalse);
    expect(LoginScreen.isOtpSubmittable('01012345678', '12345'), isFalse);
    expect(LoginScreen.isOtpSubmittable('01012345678', ''), isFalse);
    expect(LoginScreen.isOtpSubmittable('01012345678', '123456'), isTrue);
    expect(LoginScreen.isOtpSubmittable('01012345678', '1234567'), isTrue);
  });

  test('unlisted numbers are never treated as test numbers', () {
    expect(LoginScreen.isDriverTestNumber('01012345678'), isFalse);
    expect(LoginScreen.isDriverTestNumber('01021070461'), isFalse);
    for (final p in ['01099900011', '201099900044', '+201099900022', '01099900055', '01099900066']) {
      expect(LoginScreen.isDriverTestNumber(p), isTrue, reason: p);
    }
  });
}
