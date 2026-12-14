import 'package:flutter_test/flutter_test.dart';
import 'package:aksab_driver/screens/login_screen.dart';
import 'package:aksab_driver/models/user_model.dart';

// UID-as-document-ID contract for the six driver test accounts.
// Account docs are keyed by Firebase Auth UID; the phone number is a data
// field used for login/OTP lookup, never a document ID. Pure offline tests.
void main() {
  group('six driver test accounts inventory', () {
    test('exactly the six known test phones, no more, no fewer', () {
      expect(LoginScreen.driverTestPhones, hasLength(6));
      expect(
        LoginScreen.driverTestPhones,
        containsAll([
          '201099900011',
          '201099900022',
          '201099900033',
          '201099900044',
          '201099900055',
          '201099900066',
        ]),
      );
    });

    test('every test phone canonicalizes to its 20-form (phone is data, not key)',
        () {
      const forms = {
        '01099900011': '201099900011',
        '+201099900022': '201099900022',
        '00201099900033': '201099900033',
        '01099900044': '201099900044',
        '201099900055': '201099900055',
        '+201099900066': '201099900066',
      };
      for (final entry in forms.entries) {
        expect(
          LoginScreen.canonicalDriverTestPhone(entry.key),
          entry.value,
          reason: entry.key,
        );
        expect(LoginScreen.isDriverTestNumber(entry.key), isTrue);
      }
    });
  });

  group('uid is the primary account key', () {
    test('UserModel round-trip preserves uid alongside phone', () {
      final user = UserModel(
        uid: 's9vNjVsv9lakTN7QErPeX7xCXmn1',
        fullname: 'test driver',
        email: '01099900011@aksabship.com',
        phone: '201099900011',
        address: 'alex',
        role: 'free_driver',
      );
      final map = user.toMap();
      expect(map['uid'], 's9vNjVsv9lakTN7QErPeX7xCXmn1');
      expect(map['phone'], '201099900011');
      expect(map['uid'], isNot(equals(map['phone'])));
    });
  });
}
