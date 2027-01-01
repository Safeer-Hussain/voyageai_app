import 'package:sqflite/sqflite.dart';

import '../../core/storage/app_database.dart';
import '../models/activity_model.dart';
import '../models/document_model.dart';
import '../models/expense_model.dart';
import '../models/jetlag_plan_model.dart';
import '../models/packing_item_model.dart';
import '../models/trip_model.dart';
import '../models/waypoint_model.dart';

class LocalStorageDatasource {
  final AppDatabase _appDatabase;

  LocalStorageDatasource(this._appDatabase);

  Future<Database> get _db => _appDatabase.database;

  // Trips
  Future<List<TripModel>> getTrips() async {
    final db = await _db;
    final results = await db.query('trips', orderBy: 'created_at ASC');
    return results.map((m) => TripModel.fromMap(m)).toList();
  }

  Future<TripModel?> getTripById(String id) async {
    final db = await _db;
    final results = await db.query('trips', where: 'id = ?', whereArgs: [id]);
    if (results.isEmpty) return null;
    return TripModel.fromMap(results.first);
  }

  Future<void> insertTrip(TripModel trip) async {
    final db = await _db;
    await db.insert(
      'trips',
      trip.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Activities
  Future<List<ActivityModel>> getActivitiesForTrip(String tripId) async {
    final db = await _db;
    final results = await db.query(
      'activities',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'day_number ASC, time_slot ASC',
    );
    return results.map((m) => ActivityModel.fromMap(m)).toList();
  }

  Future<void> insertActivity(ActivityModel activity) async {
    final db = await _db;
    await db.insert(
      'activities',
      activity.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateActivityStatus(String activityId, bool isCompleted) async {
    final db = await _db;
    await db.update(
      'activities',
      {'is_completed': isCompleted ? 1 : 0},
      where: 'id = ?',
      whereArgs: [activityId],
    );
  }

  Future<void> deleteActivity(String activityId) async {
    final db = await _db;
    await db.delete('activities', where: 'id = ?', whereArgs: [activityId]);
  }

  // Waypoints
  Future<List<WaypointModel>> getWaypointsForTrip(String tripId) async {
    final db = await _db;
    final results = await db.query(
      'waypoints',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'day_number ASC',
    );
    return results.map((m) => WaypointModel.fromMap(m)).toList();
  }

  Future<void> insertWaypoint(WaypointModel waypoint) async {
    final db = await _db;
    await db.insert(
      'waypoints',
      waypoint.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Documents
  Future<List<DocumentModel>> getDocumentsForTrip(String tripId) async {
    final db = await _db;
    final results = await db.query(
      'documents',
      where: 'trip_id = ?',
      whereArgs: [tripId],
    );
    return results.map((m) => DocumentModel.fromMap(m)).toList();
  }

  Future<void> insertDocument(DocumentModel doc) async {
    final db = await _db;
    await db.insert(
      'documents',
      doc.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteDocument(String documentId) async {
    final db = await _db;
    await db.delete('documents', where: 'id = ?', whereArgs: [documentId]);
  }

  // Expenses
  Future<List<ExpenseModel>> getExpensesForTrip(String tripId) async {
    final db = await _db;
    final results = await db.query(
      'expenses',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'timestamp DESC',
    );
    return results.map((m) => ExpenseModel.fromMap(m)).toList();
  }

  Future<void> insertExpense(ExpenseModel expense) async {
    final db = await _db;
    await db.insert(
      'expenses',
      expense.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteExpense(String expenseId) async {
    final db = await _db;
    await db.delete('expenses', where: 'id = ?', whereArgs: [expenseId]);
  }

  // Packing Items
  Future<List<PackingItemModel>> getPackingItemsForTrip(String tripId) async {
    final db = await _db;
    final results = await db.query(
      'packing_items',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'is_essential DESC, title ASC',
    );
    return results.map((m) => PackingItemModel.fromMap(m)).toList();
  }

  Future<void> insertPackingItem(PackingItemModel item) async {
    final db = await _db;
    await db.insert(
      'packing_items',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updatePackingItemStatus(String itemId, bool isPacked) async {
    final db = await _db;
    await db.update(
      'packing_items',
      {'is_packed': isPacked ? 1 : 0},
      where: 'id = ?',
      whereArgs: [itemId],
    );
  }

  Future<void> deletePackingItem(String itemId) async {
    final db = await _db;
    await db.delete('packing_items', where: 'id = ?', whereArgs: [itemId]);
  }

  Future<void> autoPackEssentials(String tripId) async {
    final db = await _db;
    await db.update(
      'packing_items',
      {'is_packed': 1},
      where: 'trip_id = ? AND is_essential = 1',
      whereArgs: [tripId],
    );
  }

  Future<void> resetChecklist(String tripId) async {
    final db = await _db;
    await db.update(
      'packing_items',
      {'is_packed': 0},
      where: 'trip_id = ?',
      whereArgs: [tripId],
    );
  }

  // Jetlag Plans
  Future<JetlagPlanModel?> getJetlagPlanForTrip(String tripId) async {
    final db = await _db;
    final results = await db.query(
      'jetlag_plans',
      where: 'trip_id = ?',
      whereArgs: [tripId],
    );
    if (results.isEmpty) return null;
    return JetlagPlanModel.fromMap(results.first);
  }

  Future<void> insertJetlagPlan(JetlagPlanModel plan) async {
    final db = await _db;
    await db.insert(
      'jetlag_plans',
      plan.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateJetlagShiftDayCheckpoint(
    String planId,
    int dayOffset,
    bool isCompleted,
  ) async {
    final db = await _db;
    final results = await db.query(
      'jetlag_plans',
      where: 'id = ?',
      whereArgs: [planId],
    );
    if (results.isEmpty) return;

    final plan = JetlagPlanModel.fromMap(results.first);
    final updatedDays = plan.shiftDays.map((d) {
      if (d.dayOffset == dayOffset) {
        return d.copyWith(isCompleted: isCompleted);
      }
      return d;
    }).toList();

    final updatedPlan = plan.copyWith(shiftDays: updatedDays);
    await db.update(
      'jetlag_plans',
      {'shift_days_json': updatedPlan.toMap()['shift_days_json']},
      where: 'id = ?',
      whereArgs: [planId],
    );
  }

  Future<void> resetJetlagPlan(String planId) async {
    final db = await _db;
    final results = await db.query(
      'jetlag_plans',
      where: 'id = ?',
      whereArgs: [planId],
    );
    if (results.isEmpty) return;

    final plan = JetlagPlanModel.fromMap(results.first);
    final updatedDays = plan.shiftDays.map((d) {
      return d.copyWith(isCompleted: false);
    }).toList();

    final updatedPlan = plan.copyWith(shiftDays: updatedDays);
    await db.update(
      'jetlag_plans',
      {'shift_days_json': updatedPlan.toMap()['shift_days_json']},
      where: 'id = ?',
      whereArgs: [planId],
    );
  }

  // Saved Currency Conversions
  Future<List<Map<String, dynamic>>> getSavedCurrencyConversions() async {
    final db = await _db;
    return await db.query(
      'saved_currency_conversions',
      orderBy: 'created_at DESC',
      limit: 50,
    );
  }

  Future<void> insertCurrencyConversion(
    String base,
    String target,
    double baseAmount,
    double convertedAmount,
  ) async {
    final db = await _db;
    await db.insert('saved_currency_conversions', {
      'base_currency': base,
      'target_currency': target,
      'base_amount': baseAmount,
      'converted_amount': convertedAmount,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteCurrencyConversion(int id) async {
    final db = await _db;
    await db.delete(
      'saved_currency_conversions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Flight Compensation Claims
  Future<List<Map<String, dynamic>>> getFlightClaimsForTrip(
    String tripId,
  ) async {
    final db = await _db;
    return await db.query(
      'flight_compensation_claims',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'created_at DESC',
    );
  }

  Future<Map<String, dynamic>?> getFlightClaimById(String id) async {
    final db = await _db;
    final results = await db.query(
      'flight_compensation_claims',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (results.isEmpty) return null;
    return results.first;
  }

  Future<void> insertFlightClaim(Map<String, dynamic> claimMap) async {
    final db = await _db;
    await db.insert(
      'flight_compensation_claims',
      claimMap,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateFlightClaimStatus(String claimId, String status) async {
    final db = await _db;
    await db.update(
      'flight_compensation_claims',
      {'status': status},
      where: 'id = ?',
      whereArgs: [claimId],
    );
  }

  Future<void> deleteFlightClaim(String claimId) async {
    final db = await _db;
    await db.delete(
      'flight_compensation_claims',
      where: 'id = ?',
      whereArgs: [claimId],
    );
  }

  // Group Travelers & Collaborative Settlement Matrix
  Future<List<Map<String, dynamic>>> getGroupTravelersForTrip(
    String tripId,
  ) async {
    final db = await _db;
    return await db.query(
      'group_travelers',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'created_at ASC',
    );
  }

  Future<void> insertGroupTraveler(Map<String, dynamic> travelerMap) async {
    final db = await _db;
    await db.insert(
      'group_travelers',
      travelerMap,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteGroupTraveler(String travelerId) async {
    final db = await _db;
    await db.delete(
      'group_travelers',
      where: 'id = ?',
      whereArgs: [travelerId],
    );
  }

  Future<List<Map<String, dynamic>>> getGroupSharedExpensesForTrip(
    String tripId,
  ) async {
    final db = await _db;
    return await db.query(
      'group_shared_expenses',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'created_at DESC',
    );
  }

  Future<void> insertGroupSharedExpense(Map<String, dynamic> expenseMap) async {
    final db = await _db;
    await db.insert(
      'group_shared_expenses',
      expenseMap,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteGroupSharedExpense(String expenseId) async {
    final db = await _db;
    await db.delete(
      'group_shared_expenses',
      where: 'id = ?',
      whereArgs: [expenseId],
    );
  }

  Future<List<Map<String, dynamic>>> getGroupSettlementPaymentsForTrip(
    String tripId,
  ) async {
    final db = await _db;
    return await db.query(
      'group_settlement_payments',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'settled_at DESC',
    );
  }

  Future<void> insertGroupSettlementPayment(
    Map<String, dynamic> paymentMap,
  ) async {
    final db = await _db;
    await db.insert(
      'group_settlement_payments',
      paymentMap,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteGroupSettlementPayment(String paymentId) async {
    final db = await _db;
    await db.delete(
      'group_settlement_payments',
      where: 'id = ?',
      whereArgs: [paymentId],
    );
  }

  // High-Altitude Acclimatization & AMS Telemetry Check-Ins
  Future<List<Map<String, dynamic>>> getAcclimatizationCheckInsForTrip(
    String tripId,
  ) async {
    final db = await _db;
    return await db.query(
      'acclimatization_checkins',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'recorded_at DESC',
    );
  }

  Future<void> insertAcclimatizationCheckIn(
    Map<String, dynamic> checkInMap,
  ) async {
    final db = await _db;
    await db.insert(
      'acclimatization_checkins',
      checkInMap,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteAcclimatizationCheckIn(String checkInId) async {
    final db = await _db;
    await db.delete(
      'acclimatization_checkins',
      where: 'id = ?',
      whereArgs: [checkInId],
    );
  }

  Future<void> clearAcclimatizationCheckInsForTrip(String tripId) async {
    final db = await _db;
    await db.delete(
      'acclimatization_checkins',
      where: 'trip_id = ?',
      whereArgs: [tripId],
    );
  }
}
