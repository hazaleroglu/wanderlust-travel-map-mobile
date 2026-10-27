import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

void main() {
  const content = AppContent.fallback;
  const wrongPassword = ApiException(
    'E-posta veya parola hatalı.',
    code: 'AUTH_INVALID_CREDENTIALS',
    statusCode: 401,
  );
  const unverified = ApiException(
    'Giriş yapmadan önce e-posta adresinizi doğrulayın.',
    code: 'AUTH_EMAIL_NOT_VERIFIED',
    statusCode: 401,
  );
  // What the API sent before it labelled login failures.
  const unlabelled = ApiException(
    'E-posta veya parola hatalı.',
    code: 'HTTP_401',
    statusCode: 401,
  );

  test('a wrong password is not reported as an expired session', () {
    expect(
      localizedError(wrongPassword, content),
      'E-posta veya şifre hatalı.',
    );
    expect(
      localizedError(unverified, content),
      'Giriş yapmadan önce e-posta adresini doğrula.',
    );
  });

  test('on the sign-in screen any 401 means wrong credentials', () {
    expect(
      localizedAuthError(unlabelled, content),
      'E-posta veya şifre hatalı.',
    );
    expect(
      localizedAuthError(unverified, content),
      'Giriş yapmadan önce e-posta adresini doğrula.',
    );
  });

  test('elsewhere an unlabelled 401 still means the session ended', () {
    expect(
      localizedError(unlabelled, content),
      'Oturumun sona erdi. Lütfen tekrar giriş yap.',
    );
  });
}
