import 'package:accounting_pro/core/owner_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Sends the documented methods, language and filters on all owner routes',
    () async {
      final requests = <RequestOptions>[];
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              requests.add(options);
              handler.resolve(
                Response<Json>(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'ok': true,
                    if (options.method == 'POST') ...{
                      'token': 'unit-test-token',
                      'owner': {'id': 1},
                      'organization': {'id': 1},
                    },
                  },
                ),
              );
            },
          ),
        );
      final api = OwnerApi(dio: dio);
      final server = serverUri('https://example.test');
      final owner = await api.login(
        server,
        'owner@example.test',
        'unit-test-password',
        'ar',
      );
      final period = {'from': '2026-11-07', 'to': '2026-12-06'};
      await api.read(owner, 'dashboard', 'ar', period);
      await api.read(owner, 'branches', 'en');
      await api.read(owner, 'inventory', 'ar', {
        'branch_id': 3,
        'low_stock_only': 1,
        'q': 'SCR',
      });
      await api.read(owner, 'shifts', 'ar', {...period, 'branch_id': 3});

      expect(requests.map((request) => request.uri.path), [
        '/api/v1/owner/login',
        '/api/v1/owner/dashboard',
        '/api/v1/owner/branches',
        '/api/v1/owner/inventory',
        '/api/v1/owner/shifts',
      ]);
      expect(requests.map((request) => request.method), [
        'POST',
        'GET',
        'GET',
        'GET',
        'GET',
      ]);
      expect(requests.first.data, {
        'identifier': 'owner@example.test',
        'password': 'unit-test-password',
      });
      expect(requests.first.headers, isNot(contains('Authorization')));
      for (final request in requests.skip(1)) {
        expect(request.headers['Authorization'], 'Bearer unit-test-token');
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers['Content-Type'], 'application/json');
        expect(request.followRedirects, isFalse);
      }
      expect(requests[1].queryParameters, period);
      expect(requests[2].headers['Accept-Language'], 'en');
      expect(requests[3].queryParameters, {
        'branch_id': 3,
        'low_stock_only': 1,
        'q': 'SCR',
      });
      expect(requests[4].queryParameters, {...period, 'branch_id': 3});
    },
  );
}
