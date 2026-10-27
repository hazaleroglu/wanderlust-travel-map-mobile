import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

String localizedError(Object error, AppContent content) {
  if (error is! ApiException) return content.text('error.generic');
  if (error.code == 'NETWORK_UNAVAILABLE') {
    return content.text('error.networkUnavailable');
  }
  if (error.code == 'AUTH_INVALID_CREDENTIALS') {
    return content.text('error.invalidCredentials');
  }
  if (error.code == 'AUTH_EMAIL_NOT_VERIFIED') {
    return content.text('error.emailNotVerified');
  }
  if (error.statusCode == 401 || error.code == 'AUTH_SESSION_REQUIRED') {
    return content.text('error.sessionExpired');
  }
  if (error.statusCode == 404) return content.text('error.notFound');
  if (error.statusCode != null && error.statusCode! >= 500) {
    return content.text('error.server');
  }
  return content.text('error.generic');
}

/// Errors on the sign-in screen. There is no session there to expire, so a
/// 401 the server did not label (older API versions) means a wrong email or
/// password, never "session expired".
String localizedAuthError(Object error, AppContent content) {
  if (error is ApiException &&
      error.statusCode == 401 &&
      error.code != 'AUTH_EMAIL_NOT_VERIFIED') {
    return content.text('error.invalidCredentials');
  }
  return localizedError(error, content);
}
