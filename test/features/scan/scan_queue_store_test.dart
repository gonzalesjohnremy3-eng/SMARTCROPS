import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_crops/features/scan/data/shared_preferences_scan_queue_store.dart';
import 'package:smart_crops/features/scan/domain/scan_queue.dart';

QueuedScan _scan(String id) => QueuedScan(
  id: id,
  localImagePath: '/photos/$id.jpg',
  cropName: 'Rice',
  createdAt: DateTime(2026, 11, 29),
  status: QueuedScanStatus.queued,
);

void main() {
  late String? signedInAs;
  late SharedPreferencesScanQueueStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    signedInAs = 'farmer-a';
    store = SharedPreferencesScanQueueStore(currentUserId: () => signedInAs);
  });

  test('a Farmer gets their own queued scans back', () async {
    await store.save([_scan('1')]);

    expect((await store.load()).map((s) => s.id), ['1']);
  });

  test('another Farmer on the same phone sees none of them', () async {
    await store.save([_scan('1')]);
    signedInAs = 'farmer-b';

    expect(await store.load(), isEmpty);
  });

  test(
    'the first Farmer\'s scans are still there when they sign back in',
    () async {
      await store.save([_scan('1')]);
      signedInAs = 'farmer-b';
      await store.save([_scan('2')]);
      signedInAs = 'farmer-a';

      expect((await store.load()).map((s) => s.id), ['1']);
    },
  );

  test('nobody signed in means nothing queued', () async {
    await store.save([_scan('1')]);
    signedInAs = null;

    expect(await store.load(), isEmpty);
  });

  test(
    'a queue saved before scans belonged to accounts is dropped, not handed to someone',
    () async {
      SharedPreferences.setMockInitialValues({
        'smart_crops_scan_queue': [
          '{"id":"old","localImagePath":"/photos/old.jpg","cropName":"Rice","createdAt":"2026-11-01T00:00:00.000","status":"queued"}',
        ],
      });

      expect(await store.load(), isEmpty);
    },
  );
}
