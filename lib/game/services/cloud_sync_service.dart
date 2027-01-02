import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../theme/arrow_skins.dart';
import 'storage_service.dart';

/// Sort modes supported by the Global Leaderboard overlay.
enum LeaderboardSort {
  topLevels('highestLevel', 'Top Levels'),
  bestScore('bestScore', 'Best Score');

  final String firestoreField;
  final String label;

  const LeaderboardSort(this.firestoreField, this.label);
}

/// Immutable snapshot of the player's optional Google / Cloud Save session.
@immutable
class CloudAuthState {
  final bool isFirebaseAvailable;
  final bool isSignedIn;
  final bool isBusy;
  final bool isSyncing;
  final String? uid;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final String? lastError;

  const CloudAuthState({
    this.isFirebaseAvailable = false,
    this.isSignedIn = false,
    this.isBusy = false,
    this.isSyncing = false,
    this.uid,
    this.displayName,
    this.email,
    this.photoUrl,
    this.lastError,
  });

  static const CloudAuthState initial = CloudAuthState();

  CloudAuthState copyWith({
    bool? isFirebaseAvailable,
    bool? isSignedIn,
    bool? isBusy,
    bool? isSyncing,
    String? uid,
    String? displayName,
    String? email,
    String? photoUrl,
    String? lastError,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return CloudAuthState(
      isFirebaseAvailable: isFirebaseAvailable ?? this.isFirebaseAvailable,
      isSignedIn: isSignedIn ?? this.isSignedIn,
      isBusy: isBusy ?? this.isBusy,
      isSyncing: isSyncing ?? this.isSyncing,
      uid: clearUser ? null : (uid ?? this.uid),
      displayName: clearUser ? null : (displayName ?? this.displayName),
      email: clearUser ? null : (email ?? this.email),
      photoUrl: clearUser ? null : (photoUrl ?? this.photoUrl),
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Lightweight player row shown inside the Global Leaderboard.
@immutable
class LeaderboardEntry {
  final int rank;
  final String uid;
  final String displayName;
  final String? photoUrl;
  final int highestLevel;
  final int bestScore;
  final bool isCurrentUser;

  const LeaderboardEntry({
    required this.rank,
    required this.uid,
    required this.displayName,
    this.photoUrl,
    required this.highestLevel,
    required this.bestScore,
    this.isCurrentUser = false,
  });

  int metricFor(LeaderboardSort sort) =>
      sort == LeaderboardSort.topLevels ? highestLevel : bestScore;
}

/// Result returned from fetching the Global Leaderboard.
@immutable
class LeaderboardResult {
  final List<LeaderboardEntry> entries;
  final LeaderboardEntry? currentUserEntry;
  final bool fromCache;
  final bool isOfflineError;

  const LeaderboardResult({
    required this.entries,
    this.currentUserEntry,
    this.fromCache = false,
    this.isOfflineError = false,
  });
}

/// Result returned from a Google Sign-In attempt.
enum SignInOutcome {
  success,
  canceled,
  unavailable,
  failed,
}

/// Optional, offline-first Firebase Auth + Google Sign-In + Firestore Cloud Save.
///
/// Gameplay never blocks on network calls: every Firebase interaction is guarded
/// by initialization checks and `try/catch` so missing config or offline devices
/// continue seamlessly using local `shared_preferences`.
class CloudSyncService {
  CloudSyncService._();

  static final CloudSyncService instance = CloudSyncService._();

  static const String _usersCollection = 'users';
  static const Duration _minSyncInterval = Duration(seconds: 4);

  final ValueNotifier<CloudAuthState> stateNotifier =
      ValueNotifier<CloudAuthState>(CloudAuthState.initial);

  bool _initialized = false;
  bool _firebaseReady = false;
  bool _googleSignInReady = false;
  StreamSubscription<User?>? _authSub;
  DateTime? _lastSyncAttempt;
  bool _syncInFlight = false;

  /// Cached leaderboard pages keyed by sort mode for instant offline fallback.
  final Map<LeaderboardSort, List<LeaderboardEntry>> _cachedLeaderboards = {};

  CloudAuthState get state => stateNotifier.value;
  bool get isFirebaseReady => _firebaseReady;
  bool get isSignedIn => _firebaseReady && stateNotifier.value.isSignedIn;
  String? get currentUid => stateNotifier.value.uid;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Safely initializes Firebase and Google Sign-In without blocking gameplay.
  ///
  /// Returns `true` when Firebase is configured and ready to use.
  Future<bool> initialize({StorageService? storage}) async {
    if (_initialized) return _firebaseReady;
    _initialized = true;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;

      // Keep Firestore offline persistence enabled for smooth cached reads.
      try {
        _firestore.settings = const Settings(persistenceEnabled: true);
      } catch (_) {}

      await _ensureGoogleSignInInitialized();

      _authSub?.cancel();
      _authSub = _auth.authStateChanges().listen((user) {
        _updateFromUser(user);
      });

      final current = _auth.currentUser;
      _updateFromUser(current);

      if (current != null && storage != null && storage.isInitialized) {
        unawaited(mergeAndSync(storage));
      }
    } catch (e) {
      debugPrint('[CloudSyncService] Firebase unavailable (offline-only mode): $e');
      _firebaseReady = false;
      stateNotifier.value = stateNotifier.value.copyWith(
        isFirebaseAvailable: false,
        isSignedIn: false,
        clearUser: true,
      );
    }

    return _firebaseReady;
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInReady) return;
    await GoogleSignIn.instance.initialize();
    _googleSignInReady = true;
  }

  void _updateFromUser(User? user) {
    if (user == null) {
      stateNotifier.value = stateNotifier.value.copyWith(
        isFirebaseAvailable: _firebaseReady,
        isSignedIn: false,
        isBusy: false,
        clearUser: true,
      );
      return;
    }

    stateNotifier.value = stateNotifier.value.copyWith(
      isFirebaseAvailable: _firebaseReady,
      isSignedIn: true,
      uid: user.uid,
      displayName: user.displayName ?? user.email?.split('@').first ?? 'Player',
      email: user.email,
      photoUrl: user.photoURL,
      clearError: true,
    );
  }

  /// Signs in with Google via `google_sign_in` 7.x + `firebase_auth`, then
  /// performs a Smart Merge between local `shared_preferences` and `users/{uid}`.
  Future<SignInOutcome> signInWithGoogle(StorageService storage) async {
    if (!_initialized) {
      await initialize();
    }
    if (!_firebaseReady) {
      stateNotifier.value = stateNotifier.value.copyWith(
        lastError: 'Cloud Save is not configured on this build yet.',
      );
      return SignInOutcome.unavailable;
    }

    stateNotifier.value = stateNotifier.value.copyWith(
      isBusy: true,
      clearError: true,
    );

    try {
      await _ensureGoogleSignInInitialized();

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        stateNotifier.value = stateNotifier.value.copyWith(
          isBusy: false,
          lastError: 'Google Sign-In is not supported on this platform.',
        );
        return SignInOutcome.unavailable;
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const FormatException('Missing Google ID token.');
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCred = await _auth.signInWithCredential(credential);
      final user = userCred.user;
      if (user == null) {
        throw const FormatException('Firebase returned a null user.');
      }

      _updateFromUser(user);
      await storage.setHasChosenGuestMode(false);
      await mergeAndSync(storage);

      stateNotifier.value = stateNotifier.value.copyWith(
        isBusy: false,
        clearError: true,
      );
      return SignInOutcome.success;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        stateNotifier.value = stateNotifier.value.copyWith(
          isBusy: false,
          clearError: true,
        );
        return SignInOutcome.canceled;
      }
      debugPrint('[CloudSyncService] GoogleSignInException: $e');
      stateNotifier.value = stateNotifier.value.copyWith(
        isBusy: false,
        lastError: 'Sign-in failed. Please check your connection and try again.',
      );
      return SignInOutcome.failed;
    } catch (e) {
      debugPrint('[CloudSyncService] signInWithGoogle error: $e');
      stateNotifier.value = stateNotifier.value.copyWith(
        isBusy: false,
        lastError: 'Could not sign in right now. You can keep playing offline.',
      );
      return SignInOutcome.failed;
    }
  }

  /// Compares local progress in [storage] with `users/{uid}` in Firestore,
  /// merges using max/union rules, and writes the merged snapshot back to both.
  Future<void> mergeAndSync(StorageService storage) async {
    if (!_firebaseReady || !storage.isInitialized) return;
    final user = _auth.currentUser;
    if (user == null) return;
    if (_syncInFlight) return;

    _syncInFlight = true;
    stateNotifier.value = stateNotifier.value.copyWith(isSyncing: true);

    try {
      final docRef = _firestore.collection(_usersCollection).doc(user.uid);
      final snapshot = await docRef.get();
      final cloud = snapshot.data();

      final localHighestLevel = storage.maxUnlockedLevel > storage.currentLevel
          ? storage.maxUnlockedLevel
          : storage.currentLevel;
      final localBestScore = storage.highScore;
      final localCoins = storage.totalCoins;
      final localStreak = storage.storedDailyStreakCount;
      final localLastDaily = storage.lastDailyCompletedDate;
      final localSkins = storage.unlockedArrowSkins;
      final localEquipped = storage.equippedArrowSkinId;

      int mergedHighestLevel = localHighestLevel;
      int mergedBestScore = localBestScore;
      int mergedCoins = localCoins;
      int mergedStreak = localStreak;
      String? mergedLastDaily = localLastDaily;
      final mergedSkins = <String>{
        ArrowSkin.classicSlate.id,
        ...localSkins,
      };
      String mergedEquipped = localEquipped;

      if (cloud != null) {
        final cloudLevel = _asInt(cloud['highestLevel']);
        final cloudScore = _asInt(cloud['bestScore']);
        final cloudCoins = _asInt(cloud['totalCoins']);
        final cloudStreak = _asInt(cloud['dailyStreakCount']);
        final cloudLastDaily = cloud['lastDailyCompletedDate'] as String?;
        final cloudSkinsRaw = cloud['unlockedArrowSkins'];
        final cloudEquipped = cloud['equippedArrowSkinId'] as String?;

        if (cloudLevel > mergedHighestLevel) mergedHighestLevel = cloudLevel;
        if (cloudScore > mergedBestScore) mergedBestScore = cloudScore;
        if (cloudCoins > mergedCoins) mergedCoins = cloudCoins;
        if (cloudStreak > mergedStreak) mergedStreak = cloudStreak;

        if (cloudLastDaily != null && cloudLastDaily.isNotEmpty) {
          if (mergedLastDaily == null ||
              cloudLastDaily.compareTo(mergedLastDaily) > 0) {
            mergedLastDaily = cloudLastDaily;
          }
        }

        if (cloudSkinsRaw is List) {
          final validIds = ArrowSkin.all.map((s) => s.id).toSet();
          for (final item in cloudSkinsRaw) {
            if (item is String && validIds.contains(item)) {
              mergedSkins.add(item);
            }
          }
        }

        // Prefer local equipped skin if unlocked; otherwise adopt cloud skin.
        if (!mergedSkins.contains(mergedEquipped) &&
            cloudEquipped != null &&
            mergedSkins.contains(cloudEquipped)) {
          mergedEquipped = cloudEquipped;
        }
      }

      // Persist merged snapshot locally first.
      await storage.applyMergedCloudState(
        highestLevel: mergedHighestLevel,
        bestScore: mergedBestScore,
        totalCoins: mergedCoins,
        dailyStreakCount: mergedStreak,
        lastDailyCompletedDate: mergedLastDaily,
        unlockedArrowSkins: mergedSkins.toList(),
        equippedArrowSkinId: mergedEquipped,
      );

      // Push merged snapshot to Firestore.
      final resolvedName = (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? 'Player');

      await docRef.set({
        'displayName': resolvedName,
        'photoUrl': user.photoURL,
        'highestLevel': mergedHighestLevel,
        'bestScore': mergedBestScore,
        'totalCoins': mergedCoins,
        'dailyStreakCount': mergedStreak,
        'lastDailyCompletedDate': mergedLastDaily,
        'unlockedArrowSkins': mergedSkins.toList(),
        'equippedArrowSkinId': mergedEquipped,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _lastSyncAttempt = DateTime.now();
    } catch (e) {
      debugPrint('[CloudSyncService] mergeAndSync failed (staying offline): $e');
    } finally {
      _syncInFlight = false;
      stateNotifier.value = stateNotifier.value.copyWith(isSyncing: false);
    }
  }

  /// Throttled cloud push invoked only on meaningful game events:
  /// level win, new best score, daily puzzle completion, or skin unlock.
  Future<void> syncProgressIfSignedIn(
    StorageService storage, {
    bool force = false,
  }) async {
    if (!_firebaseReady || !storage.isInitialized) return;
    final user = _auth.currentUser;
    if (user == null || _syncInFlight) return;

    final now = DateTime.now();
    if (!force &&
        _lastSyncAttempt != null &&
        now.difference(_lastSyncAttempt!) < _minSyncInterval) {
      return;
    }

    _lastSyncAttempt = now;
    _syncInFlight = true;
    stateNotifier.value = stateNotifier.value.copyWith(isSyncing: true);

    try {
      final highestLevel = storage.maxUnlockedLevel > storage.currentLevel
          ? storage.maxUnlockedLevel
          : storage.currentLevel;
      final resolvedName = (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? 'Player');

      await _firestore.collection(_usersCollection).doc(user.uid).set({
        'displayName': resolvedName,
        'photoUrl': user.photoURL,
        'highestLevel': highestLevel,
        'bestScore': storage.highScore,
        'totalCoins': storage.totalCoins,
        'dailyStreakCount': storage.storedDailyStreakCount,
        'lastDailyCompletedDate': storage.lastDailyCompletedDate,
        'unlockedArrowSkins': storage.unlockedArrowSkins,
        'equippedArrowSkinId': storage.equippedArrowSkinId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[CloudSyncService] syncProgress failed (offline): $e');
    } finally {
      _syncInFlight = false;
      stateNotifier.value = stateNotifier.value.copyWith(isSyncing: false);
    }
  }

  /// Fetches the Top 50 players ordered by [sort] descending.
  ///
  /// Falls back gracefully to cached Firestore entries or the in-memory cache
  /// when offline.
  Future<LeaderboardResult> fetchLeaderboard({
    required LeaderboardSort sort,
    required StorageService storage,
    int limit = 50,
  }) async {
    if (!_firebaseReady) {
      return const LeaderboardResult(entries: [], isOfflineError: true);
    }

    final currentUser = _auth.currentUser;
    final field = sort.firestoreField;

    try {
      QuerySnapshot<Map<String, dynamic>> snapshot;
      bool fromCache = false;
      try {
        snapshot = await _firestore
            .collection(_usersCollection)
            .orderBy(field, descending: true)
            .limit(limit)
            .get(const GetOptions(source: Source.serverAndCache));
        fromCache = snapshot.metadata.isFromCache;
      } catch (_) {
        snapshot = await _firestore
            .collection(_usersCollection)
            .orderBy(field, descending: true)
            .limit(limit)
            .get(const GetOptions(source: Source.cache));
        fromCache = true;
      }

      final entries = <LeaderboardEntry>[];
      LeaderboardEntry? ownEntry;

      for (var i = 0; i < snapshot.docs.length; i++) {
        final doc = snapshot.docs[i];
        final data = doc.data();
        final isMe = currentUser != null && doc.id == currentUser.uid;
        final entry = LeaderboardEntry(
          rank: i + 1,
          uid: doc.id,
          displayName: _formatDisplayName(data['displayName']),
          photoUrl: data['photoUrl'] as String?,
          highestLevel: _asInt(data['highestLevel'], fallback: 1),
          bestScore: _asInt(data['bestScore']),
          isCurrentUser: isMe,
        );
        entries.add(entry);
        if (isMe) ownEntry = entry;
      }

      // Compute own rank if signed in and outside the Top 50.
      if (currentUser != null && ownEntry == null) {
        final myLevel = storage.maxUnlockedLevel > storage.currentLevel
            ? storage.maxUnlockedLevel
            : storage.currentLevel;
        final myScore = storage.highScore;
        final myMetric = sort == LeaderboardSort.topLevels ? myLevel : myScore;
        int estimatedRank = entries.length + 1;

        if (!fromCache) {
          try {
            final ahead = await _firestore
                .collection(_usersCollection)
                .where(field, isGreaterThan: myMetric)
                .count()
                .get();
            estimatedRank = (ahead.count ?? entries.length) + 1;
          } catch (_) {}
        }

        ownEntry = LeaderboardEntry(
          rank: estimatedRank,
          uid: currentUser.uid,
          displayName: state.displayName ?? 'You',
          photoUrl: state.photoUrl,
          highestLevel: myLevel,
          bestScore: myScore,
          isCurrentUser: true,
        );
      }

      _cachedLeaderboards[sort] = entries;
      return LeaderboardResult(
        entries: entries,
        currentUserEntry: ownEntry,
        fromCache: fromCache,
      );
    } catch (e) {
      debugPrint('[CloudSyncService] fetchLeaderboard error: $e');
      final cached = _cachedLeaderboards[sort];
      if (cached != null && cached.isNotEmpty) {
        LeaderboardEntry? ownEntry;
        if (currentUser != null) {
          for (final entry in cached) {
            if (entry.uid == currentUser.uid) {
              ownEntry = entry;
              break;
            }
          }
        }
        return LeaderboardResult(
          entries: cached,
          currentUserEntry: ownEntry,
          fromCache: true,
          isOfflineError: true,
        );
      }
      return const LeaderboardResult(entries: [], isOfflineError: true);
    }
  }

  /// Signs out from both Google Sign-In and Firebase Auth.
  Future<void> signOut() async {
    if (!_firebaseReady) return;
    stateNotifier.value = stateNotifier.value.copyWith(isBusy: true);
    try {
      await _ensureGoogleSignInInitialized();
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
      await _auth.signOut();
      _cachedLeaderboards.clear();
    } catch (e) {
      debugPrint('[CloudSyncService] signOut error: $e');
    } finally {
      stateNotifier.value = stateNotifier.value.copyWith(
        isBusy: false,
        isSignedIn: false,
        clearUser: true,
      );
    }
  }

  /// Permanently deletes `users/{uid}` in Firestore and the Firebase Auth user
  /// (Google Play compliance). Handles `requires-recent-login` by attempting a
  /// single Google re-authentication if needed.
  Future<bool> deleteAccountAndData() async {
    if (!_firebaseReady) return false;
    final user = _auth.currentUser;
    if (user == null) return false;

    stateNotifier.value = stateNotifier.value.copyWith(
      isBusy: true,
      clearError: true,
    );

    try {
      final uid = user.uid;

      // Delete Firestore document first while still authenticated.
      try {
        await _firestore.collection(_usersCollection).doc(uid).delete();
      } catch (e) {
        debugPrint('[CloudSyncService] Firestore doc delete warning: $e');
      }

      try {
        await user.delete();
      } on FirebaseAuthException catch (e) {
        if (e.code == 'requires-recent-login') {
          await _ensureGoogleSignInInitialized();
          final account = await GoogleSignIn.instance.authenticate();
          final idToken = account.authentication.idToken;
          if (idToken == null || idToken.isEmpty) rethrow;
          final cred = GoogleAuthProvider.credential(idToken: idToken);
          await user.reauthenticateWithCredential(cred);
          // Ensure doc is deleted and remove auth user.
          try {
            await _firestore.collection(_usersCollection).doc(uid).delete();
          } catch (_) {}
          await user.delete();
        } else {
          rethrow;
        }
      }

      try {
        await _ensureGoogleSignInInitialized();
        await GoogleSignIn.instance.disconnect();
      } catch (_) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
      }

      _cachedLeaderboards.clear();
      stateNotifier.value = stateNotifier.value.copyWith(
        isBusy: false,
        isSignedIn: false,
        clearUser: true,
        clearError: true,
      );
      return true;
    } catch (e) {
      debugPrint('[CloudSyncService] deleteAccountAndData error: $e');
      stateNotifier.value = stateNotifier.value.copyWith(
        isBusy: false,
        lastError:
            'Could not delete account right now. Please reconnect and try again.',
      );
      return false;
    }
  }

  void dispose() {
    _authSub?.cancel();
  }

  static int _asInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static String _formatDisplayName(dynamic raw) {
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return 'Arrow Player';
  }
}
