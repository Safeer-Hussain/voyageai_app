import '../../domain/entities/group_settlement.dart';
import '../../domain/repositories/group_settlement_repository.dart';
import '../datasources/local_storage_datasource.dart';

class GroupSettlementRepositoryImpl implements GroupSettlementRepository {
  final LocalStorageDatasource _datasource;

  GroupSettlementRepositoryImpl(this._datasource);

  @override
  Future<List<GroupTraveler>> getTravelersForTrip(String tripId) async {
    final maps = await _datasource.getGroupTravelersForTrip(tripId);
    return maps.map((m) => GroupTraveler.fromMap(m)).toList();
  }

  @override
  Future<void> addTraveler(GroupTraveler traveler) async {
    await _datasource.insertGroupTraveler(traveler.toMap());
  }

  @override
  Future<void> deleteTraveler(String travelerId) async {
    await _datasource.deleteGroupTraveler(travelerId);
  }

  @override
  Future<List<GroupSharedExpense>> getGroupExpensesForTrip(
    String tripId,
  ) async {
    final maps = await _datasource.getGroupSharedExpensesForTrip(tripId);
    return maps.map((m) => GroupSharedExpense.fromMap(m)).toList();
  }

  @override
  Future<void> addGroupExpense(GroupSharedExpense expense) async {
    await _datasource.insertGroupSharedExpense(expense.toMap());
  }

  @override
  Future<void> deleteGroupExpense(String expenseId) async {
    await _datasource.deleteGroupSharedExpense(expenseId);
  }

  @override
  Future<List<SettlementPayment>> getSettlementPaymentsForTrip(
    String tripId,
  ) async {
    final maps = await _datasource.getGroupSettlementPaymentsForTrip(tripId);
    return maps.map((m) => SettlementPayment.fromMap(m)).toList();
  }

  @override
  Future<void> addSettlementPayment(SettlementPayment payment) async {
    await _datasource.insertGroupSettlementPayment(payment.toMap());
  }

  @override
  Future<void> deleteSettlementPayment(String paymentId) async {
    await _datasource.deleteGroupSettlementPayment(paymentId);
  }
}
