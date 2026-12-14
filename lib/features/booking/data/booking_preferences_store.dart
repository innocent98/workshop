import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/booking_preferences.dart';

final bookingPreferencesStoreProvider = Provider<BookingPreferencesStore>(
  (ref) => BookingPreferencesStore(),
);

/// Kept on this device only, per account so a shared phone does not leak one
/// customer's budget into another's form.
class BookingPreferencesStore {
  static String _key(String userId) => 'booking_preferences_$userId';

  Future<BookingPreferences?> load(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_key(userId));
    if (stored == null) return null;
    try {
      return BookingPreferences.fromJson(
        jsonDecode(stored) as Map<String, dynamic>,
      );
    } on FormatException catch (e) {
      debugPrint('Ignoring unreadable booking preferences: $e');
      return null;
    }
  }

  Future<void> save(String userId, BookingPreferences preferences) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(userId), jsonEncode(preferences.toJson()));
  }
}
