import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:smart_crops/features/calendar/domain/task_draft.dart';
import 'package:smart_crops/features/scan/domain/offline_demo_diagnosis.dart';
import '../features/shop/domain/merchant_product.dart';
import '../models/app_models.dart';
import 'farm_data_loader.dart';
import 'farm_snapshot.dart';
import 'service_data_cache_store.dart';
import 'package:smart_crops/features/scan/domain/scan_failure.dart';
import 'package:smart_crops/features/auth/domain/oauth_redirect.dart';

/// How long the Farmer waits for the `scan-crop` function before the offline
/// fallback takes over. It must outlast the function's own time budget so the
/// app always gets the function's answer (see scan_timeout_contract_test).
const aiScanTimeout = Duration(seconds: 50);

/// Applies a read update to the cached notifications without a data reload.
List<AppNotification> applyNotificationReadUpdate(
  List<AppNotification> notifications, {
  String? notificationId,
}) =>
    notifications
        .map(
          (notification) => notification.isRead ||
                  (notificationId != null && notification.id != notificationId)
              ? notification
              : AppNotification.fromJson({
                  ...notification.toJson(),
                  'severity': notification.severity,
                  'is_read': true,
                }),
        )
        .toList(growable: false);

class SmartCropsService with ChangeNotifier {
  SmartCropsService({
    SupabaseClient? supabase,
    ServiceDataCacheStore? cacheStore,
    FarmDataLoader? loader,
  }) : _supabase = supabase ?? Supabase.instance.client,
       _cacheStore = cacheStore ?? ServiceDataCacheStore() {
    _loader = loader ?? SupabaseFarmDataLoader(_supabase);
  }

  final SupabaseClient _supabase;
  final ServiceDataCacheStore _cacheStore;
  late final FarmDataLoader _loader;
  RealtimeChannel? _realtimeChannel;
  bool _realtimeStarted = false;

  UserProfile? _currentUserProfile;
  List<CropItem> _availableCrops = [];
  List<CropItem> _userSelectedCrops = [];
  List<ScanHistoryItem> _scanHistory = [];
  List<AppNotification> _notifications = [];
  List<CropCalendarEvent> _calendarEvents = [];
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastUpdated;

  UserProfile? get currentUserProfile => _currentUserProfile;
  List<CropItem> get availableCrops => _availableCrops;
  List<CropItem> get userSelectedCrops => _userSelectedCrops;
  List<ScanHistoryItem> get scanHistory => _scanHistory;
  List<AppNotification> get notifications => _notifications;
  List<CropCalendarEvent> get calendarEvents => _calendarEvents;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastUpdated => _lastUpdated;

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  void _applySnapshot(FarmSnapshot snapshot) {
    _availableCrops = snapshot.availableCrops;
    _userSelectedCrops = snapshot.userCrops;
    _scanHistory = snapshot.scanHistory;
    _notifications = snapshot.notifications;
    _calendarEvents = snapshot.calendarEvents;
    _currentUserProfile = snapshot.profile ?? _currentUserProfile;
    _lastUpdated = snapshot.fetchedAt;
  }

  Future<void> initializeUserData() async {
    _isLoading = true;
    _errorMessage = null;
    await _cacheStore.useUser(_supabase.auth.currentSession?.user.id);
    notifyListeners();

    try {
      final catalog = await _loader.fetchCropsCatalog();
      final data = await _loader.fetchFarmData();

      if (data == null) {
        // Nobody signed in: keep the public catalog, never expose cached
        // private data or overwrite the cache with an empty snapshot.
        _availableCrops = catalog;
        _userSelectedCrops = [];
        _scanHistory = [];
        _notifications = [];
        _calendarEvents = [];
        return;
      }

      final snapshot = FarmSnapshot(
        availableCrops: catalog,
        userCrops: data.userCrops,
        scanHistory: data.scanHistory,
        notifications: data.notifications,
        calendarEvents: data.calendarEvents,
        fetchedAt: data.fetchedAt,
        profile: data.profile,
      );
      _applySnapshot(snapshot);
      await _cacheStore.save(snapshot);
    } catch (e) {
      debugPrint('Error initializing user data, falling back to cache: $e');
      final cached = await _cacheStore.load();
      if (cached != null) {
        _applySnapshot(cached);
      } else {
        _errorMessage = e.toString();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleCalendarEventCompletion(
    String eventId,
    bool isCompleted,
  ) async {
    final session = _supabase.auth.currentSession;
    if (session == null) return;

    await _supabase
        .from('crop_calendar_events')
        .update({'is_completed': isCompleted})
        .eq('id', eventId);
    await initializeUserData();
  }

  Future<void> addCalendarEvent(TaskDraft draft) async {
    final session = _supabase.auth.currentSession;
    if (session == null) throw StateError('Not signed in');

    await _supabase
        .from('crop_calendar_events')
        .insert(draft.toInsert(session.user.id));
    await initializeUserData();
  }

  Future<void> updateCalendarEvent(String eventId, TaskDraft draft) async {
    final session = _supabase.auth.currentSession;
    if (session == null) throw StateError('Not signed in');

    await _supabase
        .from('crop_calendar_events')
        .update(draft.toUpdate())
        .eq('id', eventId);
    await initializeUserData();
  }

  Future<void> deleteCalendarEvent(String eventId) async {
    final session = _supabase.auth.currentSession;
    if (session == null) throw StateError('Not signed in');

    await _supabase.from('crop_calendar_events').delete().eq('id', eventId);
    await initializeUserData();
  }

  /// Agri Shop (blueprint Sec 5.16): public read of partner products.
  Future<List<MerchantProduct>> fetchMerchantProducts() async {
    final rows = await _supabase
        .from('merchant_products')
        .select()
        .order('created_at', ascending: true);
    return (rows as List)
        .map((row) => MerchantProduct.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<MerchantProduct?> fetchMerchantProductById(String productId) async {
    final row = await _supabase
        .from('merchant_products')
        .select()
        .eq('id', productId)
        .maybeSingle();
    return row == null ? null : MerchantProduct.fromJson(row);
  }

  Future<void> signInWithEmail(String email, String password) async {
    await _supabase.auth.signInWithPassword(email: email, password: password);
    await initializeUserData();
  }

  Future<void> signUpWithEmail(
    String email,
    String password,
    String fullName,
    String farmName,
    String location,
    String? phoneNumber,
  ) async {
    final res = await _supabase.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'farm_name': farmName,
        'location': location,
        'phone_number': phoneNumber,
      },
    );
    if (res.user != null) {
      await initializeUserData();
    }
  }

  /// Subscribe to realtime notification inserts (blueprint Sec 4, Phase 2).
  /// Best-effort: a backend without realtime, or a missing publication,
  /// must never crash the app.
  Future<void> startRealtimeNotifications() async {
    if (_realtimeStarted) return;
    final session = _supabase.auth.currentSession;
    if (session == null) return;
    _realtimeStarted = true;
    try {
      _realtimeChannel = _supabase
          .channel('public:notifications:${session.user.id}')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'notifications',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: session.user.id,
            ),
            callback: (payload) {
              try {
                final notification = AppNotification.fromJson(
                  payload.newRecord,
                );
                _notifications = [notification, ..._notifications];
                notifyListeners();
              } catch (_) {
                // A row shape mismatch should never crash the app.
              }
            },
          )
          .subscribe();
    } catch (_) {
      _realtimeStarted = false;
    }
  }

  Future<void> stopRealtimeNotifications() async {
    final channel = _realtimeChannel;
    _realtimeChannel = null;
    _realtimeStarted = false;
    if (channel != null) {
      try {
        await _supabase.removeChannel(channel);
      } catch (_) {
        // Ignored: realtime teardown is best-effort.
      }
    }
  }

  Future<void> signOut() async {
    final userId = _supabase.auth.currentSession?.user.id;
    await stopRealtimeNotifications();
    if (userId != null) {
      try {
        await _supabase.from('device_tokens').delete().eq('user_id', userId);
      } catch (_) {
        // Best-effort: a stale token is preferable to a blocked sign-out.
      }
    }
    await _cacheStore.clear();
    await _cacheStore.useUser(null);
    await _supabase.auth.signOut();
    _currentUserProfile = null;
    _userSelectedCrops = [];
    _scanHistory = [];
    _notifications = [];
    _calendarEvents = [];
    notifyListeners();
  }

  Future<void> updateProfile(
    String fullName,
    String farmName,
    String location,
    String? phoneNumber,
  ) async {
    final session = _supabase.auth.currentSession;
    if (session == null) return;
    final userId = session.user.id;

    await _supabase
        .from('profiles')
        .update({
          'full_name': fullName,
          'farm_name': farmName,
          'location': location,
          'phone_number': phoneNumber,
        })
        .eq('id', userId);

    await initializeUserData();
  }

  /// Stores the Farmer's profile photo and points their profile at it. The
  /// address carries a version so a replaced photo is not served from cache.
  Future<void> updateAvatar(Uint8List bytes, {String extension = 'jpg'}) async {
    final session = _supabase.auth.currentSession;
    if (session == null) return;
    final userId = session.user.id;
    final path = '$userId/avatar.$extension';
    final bucket = _supabase.storage.from('avatars');

    await bucket.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        upsert: true,
        contentType: extension == 'png' ? 'image/png' : 'image/jpeg',
      ),
    );
    final url =
        '${bucket.getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';
    await _supabase
        .from('profiles')
        .update({'avatar_url': url})
        .eq('id', userId);

    await initializeUserData();
  }

  Future<void> saveUserCrops(List<String> cropIds) async {
    final session = _supabase.auth.currentSession;
    if (session == null) return;
    final userId = session.user.id;

    // Delete existing selections
    await _supabase.from('user_crops').delete().eq('user_id', userId);

    // Insert new selections
    for (var cropId in cropIds) {
      await _supabase.from('user_crops').insert({
        'user_id': userId,
        'crop_id': cropId,
      });
    }

    await initializeUserData();
  }

  Future<ScanHistoryItem?> performAiScan(
    String imageUrl,
    String cropName, {
    bool allowOfflineDemo = true,
  }) async {
    final session = _supabase.auth.currentSession;
    if (session == null) return null;

    _isLoading = true;
    notifyListeners();

    try {
      // A 200 with no usable data also counts as the AI not answering.
      var aiUnavailable = true;
      try {
        // Invoke Supabase Edge Function 'scan-crop'. The function answers
        // within its own time budget; if the AI cannot, the fallback below
        // gives the Farmer a preliminary result instead of a spinner.
        debugPrint('scan: calling scan-crop');
        final response = await _supabase.functions
            .invoke(
              'scan-crop',
              body: {
                'imageUrl': imageUrl,
                'userId': session.user.id,
                'cropName': cropName,
              },
              headers: {'Authorization': 'Bearer ${session.accessToken}'},
            )
            .timeout(aiScanTimeout);
        debugPrint('scan: scan-crop answered ${response.status}');

        // Only a real, AI-backed 200 with parseable data counts as a real scan.
        if (response.status == 200 && response.data != null) {
          final data = response.data['data'];
          if (data != null) {
            final scanItem = ScanHistoryItem.fromJson(data);
            _scanHistory.insert(0, scanItem);

            // Refresh notifications
            await initializeUserData();
            return scanItem;
          }
        }
        debugPrint(
          'AI Scan returned no usable result; demo fallback (demo=$allowOfflineDemo)',
        );
      } catch (e) {
        debugPrint('AI Scan Edge Function failed: $e');
        aiUnavailable = scanFailureMeansUnavailable(e);
      }

      // Only an unavailable AI may be covered by a preliminary result. A
      // refused photo or a crashed function is a real error and must show as one.
      if (!allowOfflineDemo || !aiUnavailable) {
        return null;
      }

      // The AI service could not answer. Insert a clearly-labeled offline demo
      // sample so the farmer sees a complete, honest-in-context result; the
      // UI marks the screen as a demo and the row is tagged source=demo_offline.
      final demo = buildOfflineDemoDiagnosis(
        cropName: cropName,
        seed: imageUrl,
      );
      final inserted = await _supabase
          .from('scan_history')
          .insert({
            'user_id': session.user.id,
            'image_url': imageUrl,
            'disease_detected': demo.diseaseDetected,
            'confidence_score': demo.confidenceScore,
            'common_crop': cropName,
            'recommended_actions': demo.recommendedActions,
            'source': 'demo_offline',
          })
          .select()
          .single();
      final scanItem = ScanHistoryItem.fromJson(inserted);
      _scanHistory.insert(0, scanItem);
      await initializeUserData();
      return scanItem;
    } catch (error) {
      debugPrint('Offline demo diagnosis failed: $error');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Saves a scan produced by the bundled on-device model. Inconclusive
  /// scans are recorded without a notification so the Farmer is not alerted
  /// about a photo that named nothing.
  Future<ScanHistoryItem?> saveLocalScan({
    required String imageUrl,
    required String cropName,
    required String diseaseDetected,
    required double confidenceScore,
    required List<String> recommendedActions,
    required String outcome,
    bool notify = true,
  }) async {
    final session = _supabase.auth.currentSession;
    if (session == null) return null;

    _isLoading = true;
    notifyListeners();

    try {
      final inserted = await _supabase
          .from('scan_history')
          .insert({
            'user_id': session.user.id,
            'image_url': imageUrl,
            'disease_detected': diseaseDetected,
            'confidence_score': confidenceScore,
            'common_crop': cropName,
            'recommended_actions': recommendedActions,
            'source': 'local_model',
            'outcome': outcome,
          })
          .select()
          .single();
      final scanItem = ScanHistoryItem.fromJson(inserted);
      _scanHistory.insert(0, scanItem);

      if (notify) {
        try {
          await _supabase.from('notifications').insert({
            'user_id': session.user.id,
            'title': 'Scan Result: $diseaseDetected',
            'message':
                'Confidence: ${confidenceScore.round()}%. Tap to view recommended actions for $cropName.',
            'scan_id': scanItem.id,
            'is_read': false,
          });
        } catch (error) {
          // The scan is saved; a missing notification must not hide it.
          debugPrint('Local scan notification failed: $error');
        }
      }

      await initializeUserData();
      return scanItem;
    } catch (error) {
      debugPrint('Local scan save failed: $error');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
    _notifications = applyNotificationReadUpdate(
      _notifications,
      notificationId: notificationId,
    );
    notifyListeners();
  }

  Future<void> markAllNotificationsAsRead() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null || unreadNotificationCount == 0) return;
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
    _notifications = applyNotificationReadUpdate(_notifications);
    notifyListeners();
  }

  Future<void> signInWithPhoneOtp(String phoneNumber) async {
    try {
      await _supabase.auth.signInWithOtp(phone: phoneNumber);
    } catch (e) {
      debugPrint('Phone OTP send error: $e');
      rethrow;
    }
  }

  Future<void> verifyPhoneOtp(String phoneNumber, String token) async {
    try {
      final res = await _supabase.auth.verifyOTP(
        phone: phoneNumber,
        token: token,
        type: OtpType.sms,
      );
      if (res.user != null) {
        await initializeUserData();
      }
    } catch (e) {
      debugPrint('Phone OTP verify error: $e');
      rethrow;
    }
  }

  Future<bool> signInWithOAuth(dynamic provider) async {
    try {
      return await _supabase.auth.signInWithOAuth(
        provider,
        redirectTo: oauthRedirectUrl(
          isWeb: kIsWeb,
          webOrigin: kIsWeb ? Uri.base.origin : null,
        ),
      );
    } catch (e) {
      debugPrint('OAuth sign-in error: $e');
      rethrow;
    }
  }
}
