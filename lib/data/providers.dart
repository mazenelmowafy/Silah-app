import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/strings.dart';
import '../core/utils.dart';
import '../logic/gamification.dart';
import '../services/auth_repository.dart';
import 'azkar_repository.dart';
import 'device_repository.dart';
import 'log_repository.dart';
import 'models.dart';
import 'prayer_times_repository.dart';
import 'settings.dart';

final sharedPrefsProvider =
    Provider<SharedPreferences>((ref) => throw UnimplementedError());

final settingsProvider = StateNotifierProvider<SettingsNotifier, Settings>(
    (ref) => SettingsNotifier(ref.watch(sharedPrefsProvider)));

final trProvider = Provider<Tr>(
    (ref) => Tr(ref.watch(settingsProvider.select((s) => s.lang))));

// ---------- Auth ----------
final authRepoProvider = Provider((ref) => AuthRepository());
final authStateProvider =
    StreamProvider<User?>((ref) => FirebaseAuth.instance.authStateChanges());
final dbProvider = Provider<FirebaseDatabase>((ref) => FirebaseDatabase.instance);

// ---------- Device ----------
final deviceRepoProvider = Provider<DeviceRepository>((ref) {
  final id = ref.watch(settingsProvider.select((s) => s.deviceId));
  return DeviceRepository(id, ref.watch(dbProvider));
});
final liveProvider = StreamProvider<LiveState?>(
    (ref) => ref.watch(deviceRepoProvider).liveStream());
final sessionsProvider = StreamProvider<List<SessionEntry>>(
    (ref) => ref.watch(deviceRepoProvider).sessionsStream());
final serverOffsetProvider = StreamProvider<int>(
    (ref) => ref.watch(deviceRepoProvider).serverOffsetStream());

// ---------- User data ----------
final logRepoProvider = Provider<LogRepository?>((ref) {
  final u = ref.watch(authStateProvider).valueOrNull;
  if (u == null) return null;
  return LogRepository(u.uid, ref.watch(dbProvider));
});
final logsProvider = StreamProvider<Map<String, Set<String>>>((ref) {
  final r = ref.watch(logRepoProvider);
  return r == null ? const Stream.empty() : r.logsStream();
});
final claimsProvider = StreamProvider<Map<String, Claim>>((ref) {
  final r = ref.watch(logRepoProvider);
  return r == null ? const Stream.empty() : r.claimsStream();
});
final azkarDaysProvider = StreamProvider<Set<String>>((ref) {
  final r = ref.watch(logRepoProvider);
  return r == null ? const Stream.empty() : r.azkarDaysStream();
});

final resetAtProvider = StreamProvider<int>((ref) {
  final r = ref.watch(logRepoProvider);
  return r == null ? const Stream.empty() : r.resetAtStream();
});

/// جلسات مكتملة لسه المستخدم ما جاوبش عليها (فرض ولا سنة؟).
/// بنستنى تحميل الجلسات والمطالبات وقت الإعادة قبل ما نطلع أي سؤال.
final pendingSessionsProvider = Provider<List<SessionEntry>>((ref) {
  final sessions = ref.watch(sessionsProvider).valueOrNull;
  final claims = ref.watch(claimsProvider).valueOrNull;
  final resetAt = ref.watch(resetAtProvider).valueOrNull;
  if (sessions == null || claims == null || resetAt == null) return const [];
  final out = sessions
      .where((s) => s.completed && s.ts > resetAt && !claims.containsKey(s.key))
      .toList()
    ..sort((a, b) => a.ts.compareTo(b.ts));
  return out;
});

final statsProvider = Provider<Stats>((ref) {
  final logs = ref.watch(logsProvider).valueOrNull ?? {};
  final claims = ref.watch(claimsProvider).valueOrNull ?? {};
  final az = ref.watch(azkarDaysProvider).valueOrNull ?? <String>{};
  final min = ref.watch(settingsProvider.select((s) => s.streakMin));
  final done = claims.values.where((c) => c.isFard).length;
  return computeStats(logs, done, az, streakMin: min);
});

// ---------- Prayer times & azkar ----------
final prayerRepoProvider = Provider<PrayerTimesRepository>((ref) =>
    PrayerTimesRepository(
        ref.watch(sharedPrefsProvider), () => ref.read(settingsProvider)));

/// [اليوم، بكرة]
final dayTimesProvider = FutureProvider<List<PrayerDay>>((ref) async {
  ref.watch(settingsProvider
      .select((s) => '${s.lat.toStringAsFixed(2)},${s.lng.toStringAsFixed(2)}'));
  final repo = ref.watch(prayerRepoProvider);
  final now = DateTime.now();
  final today = await repo.timesForDate(now);
  final tomorrow = await repo.timesForDate(dateOnly(now).add(const Duration(days: 1, hours: 1)));
  return [today, tomorrow];
});

final azkarProvider =
    FutureProvider<AzkarData>((ref) => AzkarRepository().load());
