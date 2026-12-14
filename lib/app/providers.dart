import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Root-level Riverpod provider for [FirebaseAuth].
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

/// Root-level Riverpod provider for [FirebaseFirestore].
final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

/// Root-level Riverpod provider for [FirebaseStorage].
final firebaseStorageProvider = Provider<FirebaseStorage>((ref) {
  return FirebaseStorage.instance;
});

/// Root-level Riverpod provider for [FirebaseMessaging].
final firebaseMessagingProvider = Provider<FirebaseMessaging>((ref) {
  return FirebaseMessaging.instance;
});

/// Whether the app is running in offline local demo mode (when Firebase is not configured).
final isDemoModeProvider = Provider<bool>((ref) => false);

/// Persisted [ThemeMode] controller allowing users to toggle Light, Dark, or System themes.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  static const String _prefsKey = 'app_theme_mode';

  ThemeModeNotifier() : super(ThemeMode.system) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved == 'light') {
        state = ThemeMode.light;
      } else if (saved == 'dark') {
        state = ThemeMode.dark;
      } else if (saved == 'system') {
        state = ThemeMode.system;
      }
    } catch (_) {
      // Ignore SharedPreferences errors in constrained test environments.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, mode.name);
    } catch (_) {
      // Ignore persistence errors.
    }
  }

  Future<void> cycleThemeMode(Brightness currentBrightness) async {
    final next = switch (state) {
      ThemeMode.system =>
        currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.light,
    };
    await setThemeMode(next);
  }
}

/// Global [ThemeMode] provider watched by [MyApp].
final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

/// Persisted per-user bookmarked proposal IDs for investors.
class SavedProposalsNotifier extends StateNotifier<Set<String>> {
  final String? _userId;

  SavedProposalsNotifier(this._userId) : super(const {}) {
    _load();
  }

  String get _prefsKey => 'saved_proposals_${_userId ?? 'guest'}';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_prefsKey);
      if (list != null) {
        state = list.toSet();
      }
    } catch (_) {
      // Ignore SharedPreferences errors in tests.
    }
  }

  Future<void> toggle(String proposalId) async {
    final next = Set<String>.from(state);
    if (next.contains(proposalId)) {
      next.remove(proposalId);
    } else {
      next.add(proposalId);
    }
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, next.toList());
    } catch (_) {
      // Ignore persistence errors.
    }
  }
}

/// Bookmarked proposal IDs scoped by user ID.
final savedProposalsProvider = StateNotifierProvider.family<
    SavedProposalsNotifier, Set<String>, String?>((ref, userId) {
  return SavedProposalsNotifier(userId);
});
