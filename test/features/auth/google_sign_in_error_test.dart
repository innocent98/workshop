import 'package:flutter_test/flutter_test.dart';
import 'package:workchop/core/network/api_exception.dart';
import 'package:workchop/features/auth/data/datasources/auth_remote_datasource.dart';

import '../../helpers/fake_http_adapter.dart';

void main() {
  AuthRemoteDataSource sourceFor(FakeHandler handler) =>
      AuthRemoteDataSource(dio: fakeDio(handler));

  Matcher apiError(String message, int status) => throwsA(
    isA<ApiException>()
        .having((e) => e.message, 'message', message)
        .having((e) => e.statusCode, 'statusCode', status),
  );

  test('a server-side failure reads as a sentence for the user', () async {
    final source = sourceFor(
      (o) async => jsonResponse({
        'detail': 'Firebase service account is not configured',
      }, status: 500),
    );

    await expectLater(
      source.googleSignIn(googleToken: 't'),
      apiError(AuthRemoteDataSource.googleUnavailableMessage, 500),
    );
  });

  test('a 4xx keeps the backend message, which the login page reads', () async {
    final source = sourceFor(
      (o) async => jsonResponse({
        'detail': 'user_type is required for first-time Google sign-in',
      }, status: 400),
    );

    await expectLater(
      source.googleSignIn(googleToken: 't'),
      apiError('user_type is required for first-time Google sign-in', 400),
    );
  });
}
