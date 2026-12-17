import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voyage_ai_app/core/storage/app_database.dart';
import 'package:voyage_ai_app/data/datasources/local_storage_datasource.dart';
import 'package:voyage_ai_app/data/repositories/group_settlement_repository_impl.dart';
import 'package:voyage_ai_app/domain/entities/group_settlement.dart';
import 'package:voyage_ai_app/domain/repositories/group_settlement_repository.dart';
import 'package:voyage_ai_app/presentation/group_settlement/controllers/group_settlement_controller.dart';

class MockGroupSettlementRepository implements GroupSettlementRepository {
  final List<GroupTraveler> travelers = [
    const GroupTraveler(
      id: 'trav_h_1',
      tripId: 'trip_hunza_7d',
      name: 'Safeer Hussain',
      role: 'Lead Navigator',
      avatarInitials: 'SH',
      createdAt: 1000,
    ),
    const GroupTraveler(
      id: 'trav_h_2',
      tripId: 'trip_hunza_7d',
      name: 'Bilal Khan',
      role: 'Mountain Guide',
      avatarInitials: 'BK',
      createdAt: 1001,
    ),
    const GroupTraveler(
      id: 'trav_h_3',
      tripId: 'trip_hunza_7d',
      name: 'Ayesha Tariq',
      role: 'Comms & Logistics',
      avatarInitials: 'AT',
      createdAt: 1002,
    ),
    const GroupTraveler(
      id: 'trav_h_4',
      tripId: 'trip_hunza_7d',
      name: 'Omar Farooq',
      role: 'Expedition Medic',
      avatarInitials: 'OF',
      createdAt: 1003,
    ),
  ];

  final List<GroupSharedExpense> expenses = [
    const GroupSharedExpense(
      id: 'gexp_h1',
      tripId: 'trip_hunza_7d',
      title: '4WD Prado Mountain Charter (7 Days)',
      category: 'Transport',
      paidByTravelerId: 'trav_h_1',
      originalAmount: 133680.0,
      currencyCode: 'PKR',
      amountUsd: 480.0,
      splitMode: SplitMode.equal,
      participantSharesUsd: {
        'trav_h_1': 120.0,
        'trav_h_2': 120.0,
        'trav_h_3': 120.0,
        'trav_h_4': 120.0,
      },
      createdAt: 2000,
    ),
    const GroupSharedExpense(
      id: 'gexp_h2',
      tripId: 'trip_hunza_7d',
      title: 'Serena Karimabad Lodge Suite Deposit',
      category: 'Stays',
      paidByTravelerId: 'trav_h_2',
      originalAmount: 360.0,
      currencyCode: 'USD',
      amountUsd: 360.0,
      splitMode: SplitMode.equal,
      participantSharesUsd: {
        'trav_h_1': 90.0,
        'trav_h_2': 90.0,
        'trav_h_3': 90.0,
        'trav_h_4': 90.0,
      },
      createdAt: 3000,
    ),
    const GroupSharedExpense(
      id: 'gexp_h3',
      tripId: 'trip_hunza_7d',
      title: 'Rakaposhi Glacier Porters & Entry Permits',
      category: 'Permits',
      paidByTravelerId: 'trav_h_3',
      originalAmount: 44560.0,
      currencyCode: 'PKR',
      amountUsd: 160.0,
      splitMode: SplitMode.equal,
      participantSharesUsd: {
        'trav_h_1': 40.0,
        'trav_h_2': 40.0,
        'trav_h_3': 40.0,
        'trav_h_4': 40.0,
      },
      createdAt: 4000,
    ),
    const GroupSharedExpense(
      id: 'gexp_h4',
      tripId: 'trip_hunza_7d',
      title: 'Attabad Boat Crossing & Summit Provisions',
      category: 'Food',
      paidByTravelerId: 'trav_h_4',
      originalAmount: 22280.0,
      currencyCode: 'PKR',
      amountUsd: 80.0,
      splitMode: SplitMode.equal,
      participantSharesUsd: {
        'trav_h_1': 20.0,
        'trav_h_2': 20.0,
        'trav_h_3': 20.0,
        'trav_h_4': 20.0,
      },
      createdAt: 5000,
    ),
  ];

  final List<SettlementPayment> settlements = [];

  @override
  Future<List<GroupTraveler>> getTravelersForTrip(String tripId) async =>
      travelers.where((t) => t.tripId == tripId).toList();

  @override
  Future<void> addTraveler(GroupTraveler traveler) async =>
      travelers.add(traveler);

  @override
  Future<void> deleteTraveler(String travelerId) async =>
      travelers.removeWhere((t) => t.id == travelerId);

  @override
  Future<List<GroupSharedExpense>> getGroupExpensesForTrip(
    String tripId,
  ) async => expenses.where((e) => e.tripId == tripId).toList();

  @override
  Future<void> addGroupExpense(GroupSharedExpense expense) async =>
      expenses.insert(0, expense);

  @override
  Future<void> deleteGroupExpense(String expenseId) async =>
      expenses.removeWhere((e) => e.id == expenseId);

  @override
  Future<List<SettlementPayment>> getSettlementPaymentsForTrip(
    String tripId,
  ) async => settlements.where((s) => s.tripId == tripId).toList();

  @override
  Future<void> addSettlementPayment(SettlementPayment payment) async =>
      settlements.insert(0, payment);

  @override
  Future<void> deleteSettlementPayment(String paymentId) async =>
      settlements.removeWhere((s) => s.id == paymentId);
}

class _ThrowingGroupSettlementRepository extends MockGroupSettlementRepository {
  @override
  Future<List<GroupTraveler>> getTravelersForTrip(String tripId) async {
    throw StateError('Simulated SQLite read failure');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockGroupSettlementRepository repository;
  late SharedPreferences prefs;
  late GroupSettlementController controller;

  setUp(() async {
    Get.testMode = true;
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    repository = MockGroupSettlementRepository();
    controller = GroupSettlementController(repository, prefs);
    await controller.loadTripData('trip_hunza_7d');
  });

  tearDown(() {
    Get.reset();
  });

  group('DebtMinimizationEngine & GroupSettlementController Unit Tests', () {
    test('Computes accurate squad balances and minimizes 6 pairwise edges to 3 transfers', () {
      final plan = controller.settlementPlan.value!;

      expect(controller.travelers.length, 4);
      expect(controller.sharedExpenses.length, 4);
      expect(plan.totalGroupSpendUsd, closeTo(1080.0, 0.01));
      expect(plan.averagePerPersonUsd, closeTo(270.0, 0.01));

      // Net balances: Safeer +210, Bilal +90, Ayesha -110, Omar -190
      final byId = {for (final s in plan.summaries) s.traveler.id: s};
      expect(byId['trav_h_1']!.netBalanceUsd, closeTo(210.0, 0.01));
      expect(byId['trav_h_2']!.netBalanceUsd, closeTo(90.0, 0.01));
      expect(byId['trav_h_3']!.netBalanceUsd, closeTo(-110.0, 0.01));
      expect(byId['trav_h_4']!.netBalanceUsd, closeTo(-190.0, 0.01));

      // 6 bilateral pairwise edges compressed into 3 minimal transfers
      expect(plan.naiveEdgeCount, 6);
      expect(plan.minimizedEdgeCount, 3);
      expect(plan.transactionsSaved, 3);
      expect(plan.totalOutstandingDebtUsd, closeTo(300.0, 0.01));
    });

    test(
      'Cancels cyclic triangular debts completely with zero minimal transfers',
      () {
        const a = GroupTraveler(
          id: 'a',
          tripId: 't',
          name: 'Alice',
          role: 'Member',
          avatarInitials: 'AL',
          createdAt: 1,
        );
        const b = GroupTraveler(
          id: 'b',
          tripId: 't',
          name: 'Bob',
          role: 'Member',
          avatarInitials: 'BO',
          createdAt: 2,
        );
        const c = GroupTraveler(
          id: 'c',
          tripId: 't',
          name: 'Charlie',
          role: 'Member',
          avatarInitials: 'CH',
          createdAt: 3,
        );

        final cyclicPlan = DebtMinimizationEngine.computePlan(
          travelers: const [a, b, c],
          expenses: const [
            GroupSharedExpense(
              id: 'e1',
              tripId: 't',
              title: 'Dinner',
              category: 'Food',
              paidByTravelerId: 'a',
              originalAmount: 50,
              currencyCode: 'USD',
              amountUsd: 50,
              splitMode: SplitMode.exact,
              participantSharesUsd: {'b': 50},
              createdAt: 10,
            ),
            GroupSharedExpense(
              id: 'e2',
              tripId: 't',
              title: 'Fuel',
              category: 'Transport',
              paidByTravelerId: 'b',
              originalAmount: 50,
              currencyCode: 'USD',
              amountUsd: 50,
              splitMode: SplitMode.exact,
              participantSharesUsd: {'c': 50},
              createdAt: 20,
            ),
            GroupSharedExpense(
              id: 'e3',
              tripId: 't',
              title: 'Tickets',
              category: 'Permits',
              paidByTravelerId: 'c',
              originalAmount: 50,
              currencyCode: 'USD',
              amountUsd: 50,
              splitMode: SplitMode.exact,
              participantSharesUsd: {'a': 50},
              createdAt: 30,
            ),
          ],
          settlements: const [],
        );

        expect(cyclicPlan.naiveEdgeCount, 3);
        expect(cyclicPlan.minimizedTransfers, isEmpty);
        expect(cyclicPlan.isFullySettled, isTrue);
        expect(cyclicPlan.transactionsSaved, 3);
      },
    );

    test('Distributes odd cents deterministically so equal shares sum strictly to total', () {
      final shares = GroupSharedExpense.buildEqualShares(
        totalUsd: 100.0,
        travelerIds: const ['t1', 't2', 't3'],
      );

      expect(shares.length, 3);
      expect(shares['t1'], 33.34);
      expect(shares['t2'], 33.33);
      expect(shares['t3'], 33.33);
      final total = shares.values.fold<double>(0.0, (s, v) => s + v);
      expect(total, closeTo(100.0, 0.001));
    });

    test('Logs multi-currency equal expense, settles debt edge, and reverts cleanly', () async {
      final ok = await controller.addEqualSharedExpense(
        tripId: 'trip_hunza_7d',
        title: 'Helicopter Evacuation Insurance',
        category: 'Permits',
        paidByTravelerId: 'trav_h_1',
        originalAmount: 27850.0, // Equals 100.0 USD at 278.50 PKR/USD
        currencyCode: 'PKR',
        participantIds: const ['trav_h_1', 'trav_h_2'],
      );

      expect(ok, isTrue);
      expect(controller.sharedExpenses.length, 5);
      expect(
        controller.settlementPlan.value!.totalGroupSpendUsd,
        closeTo(1180.0, 0.01),
      );

      // Record first recommended transfer as settled
      final firstTransfer =
          controller.settlementPlan.value!.minimizedTransfers.first;
      final priorOutstanding =
          controller.settlementPlan.value!.totalOutstandingDebtUsd;

      await controller.recordMinimizedSettlement(
        tripId: 'trip_hunza_7d',
        transfer: firstTransfer,
        method: 'Wise / Revolut',
      );

      expect(controller.settlementPayments.length, 1);
      expect(
        controller.settlementPlan.value!.totalSettledUsd,
        closeTo(firstTransfer.amountUsd, 0.01),
      );
      expect(
        controller.settlementPlan.value!.totalOutstandingDebtUsd,
        closeTo(priorOutstanding - firstTransfer.amountUsd, 0.02),
      );

      // Revert settlement
      await controller.deleteSettlementPayment(
        controller.settlementPayments.first.id,
      );
      expect(controller.settlementPayments, isEmpty);
      expect(
        controller.settlementPlan.value!.totalOutstandingDebtUsd,
        closeTo(priorOutstanding, 0.02),
      );
    });

    test(
      'Rejects mismatched exact split amounts and accepts balanced exact split',
      () async {
        final badResult = await controller.addExactSharedExpense(
          tripId: 'trip_hunza_7d',
          title: 'Mismatched Split',
          category: 'Gear',
          paidByTravelerId: 'trav_h_1',
          originalAmount: 100.0,
          currencyCode: 'USD',
          participantSharesOriginal: const {'trav_h_1': 40.0, 'trav_h_2': 40.0},
        );
        expect(badResult, isFalse);

        final goodResult = await controller.addExactSharedExpense(
          tripId: 'trip_hunza_7d',
          title: 'Balanced Technical Split',
          category: 'Gear',
          paidByTravelerId: 'trav_h_1',
          originalAmount: 100.0,
          currencyCode: 'USD',
          participantSharesOriginal: const {'trav_h_1': 30.0, 'trav_h_2': 70.0},
        );
        expect(goodResult, isTrue);
        expect(
          controller.sharedExpenses.first.splitMode,
          equals(SplitMode.exact),
        );
      },
    );

    test('Adds traveler, guards removal with active entries, and generates currency summary', () async {
      // Guard existing traveler referenced in expenses
      final blockedRemove = await controller.removeTraveler('trav_h_1');
      expect(blockedRemove, isFalse);
      expect(controller.travelers.length, 4);

      // Add new unreferenced traveler and then remove cleanly
      final added = await controller.addTraveler(
        tripId: 'trip_hunza_7d',
        name: 'Zara Siddiqui',
        role: 'Photographer',
      );
      expect(added, isTrue);
      expect(controller.travelers.length, 5);
      final addedTraveler = controller.travelers.last;
      expect(addedTraveler.avatarInitials, 'ZS');

      final allowedRemove = await controller.removeTraveler(addedTraveler.id);
      expect(allowedRemove, isTrue);
      expect(controller.travelers.length, 4);

      // Currency formatting & summary generation
      controller.setDisplayCurrency('PKR');
      final summary = controller.generateReadableSettlementSummary();
      expect(summary, contains('Display Currency: PKR'));
      expect(summary, contains('RECOMMENDED MINIMAL SETTLEMENT TRANSFERS:'));
    });

    test(
      'Guarantees isLoading resets to false on repository exception',
      () async {
        final brokenCtrl = GroupSettlementController(
          _ThrowingGroupSettlementRepository(),
          prefs,
        );

        await expectLater(
          brokenCtrl.loadTripData('trip_hunza_7d'),
          throwsStateError,
        );
        expect(brokenCtrl.isLoading.value, isFalse);
      },
    );

    test('Persists travelers, shared expenses, and settlements via SQLite GroupSettlementRepositoryImpl', () async {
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
      final sqliteRepo = GroupSettlementRepositoryImpl(datasource);

      final seededTravelers = await sqliteRepo.getTravelersForTrip(
        'trip_hunza_7d',
      );
      final seededExpenses = await sqliteRepo.getGroupExpensesForTrip(
        'trip_hunza_7d',
      );
      final seededSwissStl = await sqliteRepo.getSettlementPaymentsForTrip(
        'trip_swiss_4d',
      );

      expect(seededTravelers.length, 4);
      expect(seededExpenses.length, 4);
      expect(seededSwissStl.length, 1);

      final customTraveler = GroupTraveler(
        id: 'trav_db_test',
        tripId: 'trip_hunza_7d',
        name: 'Hamza Qureshi',
        role: 'Alpine Support',
        avatarInitials: 'HQ',
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      await sqliteRepo.addTraveler(customTraveler);

      final reloaded = await sqliteRepo.getTravelersForTrip('trip_hunza_7d');
      expect(reloaded.any((t) => t.id == 'trav_db_test'), isTrue);

      await appDb.clearAll();
      expect(await sqliteRepo.getTravelersForTrip('trip_hunza_7d'), isEmpty);
      await db.close();
    });
  });
}
