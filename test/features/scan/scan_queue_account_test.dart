import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_crops/features/scan/domain/scan_queue.dart';
import 'package:smart_crops/features/scan/services/scan_queue_provider.dart';
import 'package:smart_crops/services/smart_crops_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _OwnerStore implements ScanQueueStore {
  final Map<String, List<QueuedScan>> byOwner = {};
  String owner = 'farmer-a';

  @override
  Future<List<QueuedScan>> load() async => byOwner[owner] ?? [];

  @override
  Future<void> save(List<QueuedScan> items) async => byOwner[owner] = items;
}

class _Service extends SmartCropsService {
  void announceChange() => notifyListeners();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    try {
      await Supabase.initialize(
        url: 'https://test.supabase.co',
        anonKey: 'test-anon-key',
      );
    } catch (_) {
      // Already initialized.
    }
  });

  test('the waiting-scans count follows the Farmer who is signed in', () async {
    final store = _OwnerStore();
    store.byOwner['farmer-a'] = [
      QueuedScan(
        id: '1',
        localImagePath: '/photos/1.jpg',
        cropName: 'Rice',
        createdAt: DateTime(2026, 11, 29),
        status: QueuedScanStatus.queued,
      ),
    ];
    final service = _Service();
    final provider = ScanQueueProvider(store: store, service: service);
    await provider.initialize();
    expect(provider.queuedCount, 1);

    store.owner = 'farmer-b';
    service.announceChange();
    await Future<void>.delayed(Duration.zero);

    expect(provider.queuedCount, 0);
    provider.dispose();
  });
}
