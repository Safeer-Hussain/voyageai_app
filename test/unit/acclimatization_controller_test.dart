import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voyage_ai_app/core/storage/app_database.dart';
import 'package:voyage_ai_app/data/datasources/local_storage_datasource.dart';
import 'package:voyage_ai_app/data/repositories/acclimatization_repository_impl.dart';
import 'package:voyage_ai_app/domain/entities/acclimatization.dart';
import 'package:voyage_ai_app/domain/repositories/acclimatization_repository.dart';
import 'package:voyage_ai_app/presentation/acclimatization/controllers/acclimatization_controller.dart';

class MockAcclimatizationRepository implements AcclimatizationRepository {
  final List<AcclimatizationCheckIn> items = [
    const AcclimatizationCheckIn(
      id: 'ams_h1',
      tripId: 'trip_hunza_7d',
      checkpointName: 'Skardu Airport Staging',
      altitudeMeters: 2228.0,
      spo2Percent: 95,
      heartRateBpm: 72,
      headacheScore: 0,
      giScore: 0,
      fatigueScore: 0,
      dizzinessScore: 0,
      redFlags: [],
      hydrationLiters: 3.2,
      notes: 'Baseline arrival telemetry.',
      recordedAt: 1000,
    ),
    const AcclimatizationCheckIn(
      id: 'ams_h2',
      tripId: 'trip_hunza_7d',
      checkpointName: 'Karimabad Serena Base',
      altitudeMeters: 2438.0,
      spo2Percent: 93,
      heartRateBpm: 78,
      headacheScore: 0,
      giScore: 0,
      fatigueScore: 1,
      dizzinessScore: 0,
      redFlags: [],
      hydrationLiters: 3.5,
      notes: 'Mild travel fatigue.',
      recordedAt: 2000,
    ),
    const AcclimatizationCheckIn(
      id: 'ams_h3',
      tripId: 'trip_hunza_7d',
      checkpointName: 'Passu Glacier Camp',
      altitudeMeters: 3180.0,
      spo2Percent: 88,
      heartRateBpm: 88,
      headacheScore: 1,
      giScore: 0,
      fatigueScore: 1,
      dizzinessScore: 1,
      redFlags: [],
      hydrationLiters: 4.0,
      notes: 'Mild AMS onset at camp.',
      recordedAt: 3000,
    ),
  ];

  @override
  Future<List<AcclimatizationCheckIn>> getCheckInsForTrip(
    String tripId,
  ) async => items.where((c) => c.tripId == tripId).toList();

  @override
  Future<void> addCheckIn(AcclimatizationCheckIn checkIn) async =>
      items.insert(0, checkIn);

  @override
  Future<void> deleteCheckIn(String checkInId) async =>
      items.removeWhere((c) => c.id == checkInId);

  @override
  Future<void> clearCheckInsForTrip(String tripId) async =>
      items.removeWhere((c) => c.tripId == tripId);
}

class _ThrowingAcclimatizationRepository extends MockAcclimatizationRepository {
  @override
  Future<List<AcclimatizationCheckIn>> getCheckInsForTrip(String tripId) async {
    throw StateError('Simulated SQLite acclimatization read failure');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAcclimatizationRepository repo;
  late AcclimatizationController controller;

  setUp(() async {
    Get.testMode = true;
    Get.reset();
    repo = MockAcclimatizationRepository();
    controller = AcclimatizationController(repo);
    await controller.loadTripData('trip_hunza_7d');
  });

  tearDown(() {
    Get.reset();
  });

  group('AcclimatizationEngine & Controller Unit Tests', () {
    test('Computes ISA barometric pressure and effective oxygen percentage accurately', () {
      expect(
        AcclimatizationEngine.estimatePressureHpa(0),
        closeTo(1013.3, 0.2),
      );
      expect(
        AcclimatizationEngine.estimateEffectiveOxygenPercent(0),
        closeTo(100.0, 0.1),
      );

      // ~2450m: ~751 hPa, ~74.2% effective O2
      final p2450 = AcclimatizationEngine.estimatePressureHpa(2450);
      final o2450 = AcclimatizationEngine.estimateEffectiveOxygenPercent(2450);
      expect(p2450, greaterThan(740));
      expect(p2450, lessThan(765));
      expect(o2450, greaterThan(72));
      expect(o2450, lessThan(76));

      // ~5000m: ~540 hPa, ~53.3% effective O2
      final o5000 = AcclimatizationEngine.estimateEffectiveOxygenPercent(5000);
      expect(o5000, greaterThan(51));
      expect(o5000, lessThan(56));
    });

    test('Enforces 2018 Lake Louise AMS rule requiring headache >= 1 and flags severity tiers', () {
      // High GI + fatigue + dizziness WITHOUT headache => NOT AMS
      const noHeadache = AcclimatizationCheckIn(
        id: 'c0',
        tripId: 't',
        checkpointName: 'Camp',
        altitudeMeters: 3500,
        spo2Percent: 89,
        heartRateBpm: 84,
        headacheScore: 0,
        giScore: 2,
        fatigueScore: 2,
        dizzinessScore: 2,
        redFlags: [],
        hydrationLiters: 3.5,
        notes: '',
        recordedAt: 1,
      );
      expect(noHeadache.lakeLouiseScore, 6);
      expect(noHeadache.amsSeverity, AmsSeverity.none);

      // Mild (3-5 with headache >= 1)
      final mild = noHeadache.copyWith(
        headacheScore: 1,
        giScore: 1,
        fatigueScore: 1,
        dizzinessScore: 0,
      );
      expect(mild.amsSeverity, AmsSeverity.mild);

      // Moderate (6-9 with headache >= 1)
      final moderate = noHeadache.copyWith(
        headacheScore: 2,
        giScore: 2,
        fatigueScore: 2,
        dizzinessScore: 1,
      );
      expect(moderate.amsSeverity, AmsSeverity.moderate);

      // Severe (10-12 with headache >= 1)
      final severe = noHeadache.copyWith(
        headacheScore: 3,
        giScore: 3,
        fatigueScore: 2,
        dizzinessScore: 2,
      );
      expect(severe.amsSeverity, AmsSeverity.severe);
    });

    test('Overrides to emergency severity immediately on HACE/HAPE red flags or SpO2 < 70%', () {
      const ataxiaCase = AcclimatizationCheckIn(
        id: 'e1',
        tripId: 't',
        checkpointName: 'High Pass',
        altitudeMeters: 4800,
        spo2Percent: 80,
        heartRateBpm: 108,
        headacheScore: 1,
        giScore: 0,
        fatigueScore: 0,
        dizzinessScore: 0,
        redFlags: [EmergencySymptomFlag.ataxia],
        hydrationLiters: 3.0,
        notes: 'Staggering gait.',
        recordedAt: 10,
      );
      expect(ataxiaCase.amsSeverity, AmsSeverity.emergency);

      final hypoxicCase = ataxiaCase.copyWith(
        redFlags: const [],
        spo2Percent: 68,
      );
      expect(hypoxicCase.amsSeverity, AmsSeverity.emergency);

      final risk = AcclimatizationEngine.analyze(
        checkIns: [ataxiaCase],
        liveAltitudeMeters: 4800,
      );
      expect(risk.hasRedFlags, isTrue);
      expect(risk.tacticalActionPlan, contains('IMMEDIATE EMERGENCY'));
      expect(risk.recommendedRestDays, 2);
    });

    test('Detects unsafe UIAA/WMS ascent rate (>500m/day above 3000m) and computes rest days', () {
      final risk = controller.analysis.value!;
      // Latest seeded mock entry jumped 2438m -> 3180m (+742m)
      expect(risk.sleepAscentDeltaMeters, closeTo(742.0, 0.1));
      expect(risk.isAscentRateUnsafe, isTrue);
      expect(risk.recommendedRestDays, greaterThanOrEqualTo(1));
      expect(risk.currentSeverity, AmsSeverity.mild);
    });

    test('Logs, filters, toggles metric/imperial units, deletes check-ins, and exports dossier', () async {
      // Validation rejects empty name or invalid SpO2
      final badName = await controller.logCheckIn(
        tripId: 'trip_hunza_7d',
        checkpointName: '   ',
        altitudeMeters: 3000,
        spo2Percent: 90,
        heartRateBpm: 80,
        headacheScore: 0,
        giScore: 0,
        fatigueScore: 0,
        dizzinessScore: 0,
        redFlags: const [],
        hydrationLiters: 3.0,
        notes: '',
      );
      expect(badName, isFalse);

      final badSpo2 = await controller.logCheckIn(
        tripId: 'trip_hunza_7d',
        checkpointName: 'Camp B',
        altitudeMeters: 3000,
        spo2Percent: 120,
        heartRateBpm: 80,
        headacheScore: 0,
        giScore: 0,
        fatigueScore: 0,
        dizzinessScore: 0,
        redFlags: const [],
        hydrationLiters: 3.0,
        notes: '',
      );
      expect(badSpo2, isFalse);

      // Valid entry
      final ok = await controller.logCheckIn(
        tripId: 'trip_hunza_7d',
        checkpointName: 'Batura Glacier Saddle',
        altitudeMeters: 3420,
        spo2Percent: 89,
        heartRateBpm: 85,
        headacheScore: 0,
        giScore: 0,
        fatigueScore: 1,
        dizzinessScore: 0,
        redFlags: const [],
        hydrationLiters: 4.0,
        notes: 'Stabilizing well after rest day.',
      );
      expect(ok, isTrue);
      expect(controller.checkIns.length, 4);

      // Filter by mild AMS
      controller.setSeverityFilter(AmsSeverity.mild);
      expect(controller.filteredCheckIns.length, 1);
      expect(
        controller.filteredCheckIns.first.checkpointName,
        'Passu Glacier Camp',
      );
      controller.setSeverityFilter(null);
      expect(controller.filteredCheckIns.length, 4);

      // Toggle unit system m <-> ft
      expect(controller.formatAltitude(3000), '3000 m');
      controller.toggleUnitSystem();
      expect(controller.formatAltitude(3000), contains('ft'));

      // Live telemetry sync
      controller.syncAltitudeFromTelemetry(3612.5, notifyUser: false);
      expect(controller.liveAltitudeMeters.value, 3612.5);

      // Clinical dossier text
      final dossier = controller.generateClinicalDossierText();
      expect(dossier, contains('2018 Lake Louise AMS Score'));
      expect(dossier, contains('Batura Glacier Saddle'));

      // Delete latest entry
      final addedId = controller.checkIns.first.id;
      await controller.deleteCheckIn(addedId);
      expect(controller.checkIns.length, 3);
    });

    test(
      'Guarantees isLoading resets to false on repository exception',
      () async {
        final brokenCtrl = AcclimatizationController(
          _ThrowingAcclimatizationRepository(),
        );
        await expectLater(
          brokenCtrl.loadTripData('trip_hunza_7d'),
          throwsStateError,
        );
        expect(brokenCtrl.isLoading.value, isFalse);
      },
    );

    test('Persists acclimatization check-ins via SQLite AcclimatizationRepositoryImpl', () async {
      sqfliteFfiInit();
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      await db.execute('''
          CREATE TABLE trips (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            destination TEXT NOT NULL,
            duration_days INTEGER NOT NULL,
            pace TEXT NOT NULL,
            budget_tier TEXT NOT NULL,
            total_budget_usd REAL NOT NULL,
            image_asset TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
      await db.execute('''
          CREATE TABLE activities (id TEXT PRIMARY KEY, trip_id TEXT, day_number INTEGER, time_slot TEXT, title TEXT, description TEXT, category TEXT, cost_usd REAL, is_completed INTEGER, latitude REAL, longitude REAL)
        ''');
      await db.execute('''
          CREATE TABLE waypoints (id TEXT PRIMARY KEY, trip_id TEXT, day_number INTEGER, name TEXT, latitude REAL, longitude REAL, category TEXT, altitude_meters REAL, local_tips TEXT, transit_duration_mins INTEGER)
        ''');
      await db.execute('''
          CREATE TABLE documents (id TEXT PRIMARY KEY, trip_id TEXT, type TEXT, title TEXT, origin_iata TEXT, destination_iata TEXT, flight_or_booking_number TEXT, gate TEXT, seat TEXT, boarding_time TEXT, pnr_code TEXT, carrier_name TEXT, qr_payload TEXT, notes TEXT)
        ''');
      await db.execute('''
          CREATE TABLE expenses (id TEXT PRIMARY KEY, trip_id TEXT, title TEXT, category TEXT, original_amount REAL, currency_code TEXT, amount_usd REAL, split_count INTEGER, timestamp INTEGER)
        ''');

      final appDb = AppDatabase(db: db);
      await appDb.seedInitialDataIfEmpty();

      final datasource = LocalStorageDatasource(appDb);
      final sqliteRepo = AcclimatizationRepositoryImpl(datasource);

      final seededHunza = await sqliteRepo.getCheckInsForTrip('trip_hunza_7d');
      expect(seededHunza.length, 5);

      final customCheckIn = AcclimatizationCheckIn(
        id: 'ams_db_test',
        tripId: 'trip_hunza_7d',
        checkpointName: 'Ultar Meadow Ridge',
        altitudeMeters: 3300.0,
        spo2Percent: 87,
        heartRateBpm: 90,
        headacheScore: 1,
        giScore: 0,
        fatigueScore: 1,
        dizzinessScore: 0,
        redFlags: const [EmergencySymptomFlag.restingDyspnea],
        hydrationLiters: 4.1,
        notes: 'Testing red-flag JSON persistence.',
        recordedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await sqliteRepo.addCheckIn(customCheckIn);

      final reloaded = await sqliteRepo.getCheckInsForTrip('trip_hunza_7d');
      final found = reloaded.firstWhere((c) => c.id == 'ams_db_test');
      expect(found.redFlags, [EmergencySymptomFlag.restingDyspnea]);
      expect(found.amsSeverity, AmsSeverity.emergency);

      await appDb.clearAll();
      expect(await sqliteRepo.getCheckInsForTrip('trip_hunza_7d'), isEmpty);
      await db.close();
    });
  });
}
