import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/scan_queue.dart';

const _storageKey = 'smart_crops_scan_queue';

/// Offline scans waiting to upload, kept per Farmer.
///
/// Uploading uses whoever is signed in when it runs, so a queue shared by
/// every account on the phone would send one Farmer's photos into another's
/// history. Each account has its own queue and only the signed-in Farmer's is
/// ever read or written.
class SharedPreferencesScanQueueStore implements ScanQueueStore {
  SharedPreferencesScanQueueStore({String? Function()? currentUserId})
    : _currentUserId = currentUserId ?? _signedInUserId;

  final String? Function() _currentUserId;

  static String? _signedInUserId() {
    try {
      return Supabase.instance.client.auth.currentSession?.user.id;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<QueuedScan>> load() async {
    final prefs = await SharedPreferences.getInstance();
    // Before queues belonged to accounts there was one shared list, and there is
    // no way to tell whose photos it holds. Drop it rather than hand it on.
    await prefs.remove(_storageKey);

    final userId = _currentUserId();
    if (userId == null) return [];

    final raw = prefs.getStringList('${_storageKey}_$userId');
    if (raw == null || raw.isEmpty) {
      return [];
    }

    return raw
        .map((entry) => Map<String, Object?>.from(jsonDecode(entry) as Map))
        .map(QueuedScan.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> save(List<QueuedScan> items) async {
    final userId = _currentUserId();
    if (userId == null) return;

    final prefs = await SharedPreferences.getInstance();
    final raw = items.map((item) => jsonEncode(item.toJson())).toList();
    await prefs.setStringList('${_storageKey}_$userId', raw);
  }
}
