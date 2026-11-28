import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_crops/models/app_models.dart';
import 'package:smart_crops/services/farm_data_loader.dart';
import 'package:smart_crops/services/farm_snapshot.dart';
import 'package:smart_crops/services/smart_crops_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Loader implements FarmDataLoader {
  @override
  Future<List<CropItem>> fetchCropsCatalog() async => [];

  @override
  Future<FarmSnapshot?> fetchFarmData() async => FarmSnapshot(
    availableCrops: const [],
    userCrops: const [],
    scanHistory: const [],
    notifications: const [],
    calendarEvents: [
      CropCalendarEvent(
        id: 'e1',
        userId: 'farmer-a',
        eventTitle: 'Spray the rice',
        eventCategory: 'Nutrition',
        scheduledDate: DateTime(2026, 12, 1),
        isCompleted: false,
        priority: 'Normal',
      ),
    ],
    fetchedAt: DateTime(2026, 11, 29),
  );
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

  test('signing out forgets the Farmer\'s calendar tasks', () async {
    final service = SmartCropsService(loader: _Loader());
    await service.initializeUserData();

    await service.signOut();

    expect(service.calendarEvents, isEmpty);
  });
}
