import 'package:accounting_pro/core/owner_api.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Encrypted offline snapshot is scoped to account, server and filters',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final vault = OwnerVault();
      final server = serverUri('https://example.test');
      OwnerSession session({
        Uri? origin,
        int owner = 1,
        int organization = 1,
      }) => OwnerSession(
        server: origin ?? server,
        token: 'test-token',
        owner: {'id': owner},
        organization: {'id': organization},
      );
      final active = session();
      final query = {'from': '2026-11-07', 'to': '2026-12-06'};
      final response = {
        'ok': true,
        'totals': <String, dynamic>{},
        'filters': query,
      };

      await vault.save(active);
      await vault.saveSnapshot(active, query, response);
      expect((await vault.readSnapshot(active, query))?['data'], response);
      expect(await vault.readSnapshot(session(owner: 2), query), isNull);
      expect(await vault.readSnapshot(session(organization: 2), query), isNull);
      expect(
        await vault.readSnapshot(
          session(origin: serverUri('https://other.example.test')),
          query,
        ),
        isNull,
      );
      expect(
        await vault.readSnapshot(active, {...query, 'branch_id': 2}),
        isNull,
      );

      await vault.clear();
      expect(await vault.restore(), isNull);
      expect(await vault.readSnapshot(active, query), isNull);
    },
  );
}
