import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/core/countries/countries.dart';
import 'package:wanderlust_mobile/features/auth/domain/auth_user.dart';

void main() {
  test('names countries in Turkish and English with a flag', () {
    final turkey = countryByCode('TR')!;
    expect(turkey.name('tr-TR'), 'Türkiye');
    expect(countryByCode('DE')!.name('tr-TR'), 'Almanya');
    expect(countryByCode('DE')!.name('en-US'), 'Germany');
    expect(turkey.flag, '🇹🇷');
    expect(countryByCode('ZZ'), isNull);
    expect(countryByCode(null), isNull);
  });

  test('lists each code once', () {
    final codes = countries.map((country) => country.code).toList();
    expect(codes.toSet(), hasLength(codes.length));
    expect(codes, containsAll(['TR', 'XK', 'CY', 'AZ']));
  });

  test('keeps the home country through the cached user JSON', () {
    final user = AuthUser.fromJson({
      'id': 'u1',
      'email': 'a@b.c',
      'displayName': 'Gezgin',
      'avatar': '🧭',
      'homeCountry': 'TR',
    });
    expect(user.homeCountry, 'TR');
    expect(AuthUser.fromJson(user.toJson()).homeCountry, 'TR');
    expect(
      AuthUser.fromJson({'id': 'u2', 'email': 'x@y.z', 'displayName': 'Eski'})
          .homeCountry,
      isNull,
    );
  });
}
