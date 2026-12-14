import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workchop/core/network/auth_interceptor.dart';
import 'package:workchop/core/services/auth_session_service.dart';
import 'package:workchop/core/services/token_storage_service.dart';

import '../../helpers/fake_http_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final storage = TokenStorageService();
  late List<String> forced;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await storage.saveToken('old-token');
    forced = [];
    final sub = AuthSessionService.instance.forcedLogoutStream.listen(
      forced.add,
    );
    addTearDown(sub.cancel);
  });

  Future<void> get(Future<void> Function() beforeAnswering) async {
    final dio = fakeDio((o) async {
      await beforeAnswering();
      return jsonResponse({
        'detail': 'Could not validate credentials',
      }, status: 401);
    })..interceptors.add(AuthInterceptor());
    await expectLater(
      dio.get<dynamic>('/anything'),
      throwsA(isA<DioException>()),
    );
    await pumpEventQueue();
  }

  test('a rejected current token ends the session', () async {
    await get(() async {});

    expect(forced, hasLength(1));
    expect(await storage.getToken(), isNull);
  });

  test('a late 401 for a replaced token keeps the new session', () async {
    // The token is swapped while this request is in flight, as happens after
    // an email change.
    await get(() => storage.saveToken('new-token'));

    expect(forced, isEmpty);
    expect(await storage.getToken(), 'new-token');
  });
}
