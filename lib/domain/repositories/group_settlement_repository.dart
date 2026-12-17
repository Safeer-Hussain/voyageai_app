import '../entities/group_settlement.dart';

abstract class GroupSettlementRepository {
  Future<List<GroupTraveler>> getTravelersForTrip(String tripId);
  Future<void> addTraveler(GroupTraveler traveler);
  Future<void> deleteTraveler(String travelerId);

  Future<List<GroupSharedExpense>> getGroupExpensesForTrip(String tripId);
  Future<void> addGroupExpense(GroupSharedExpense expense);
  Future<void> deleteGroupExpense(String expenseId);

  Future<List<SettlementPayment>> getSettlementPaymentsForTrip(String tripId);
  Future<void> addSettlementPayment(SettlementPayment payment);
  Future<void> deleteSettlementPayment(String paymentId);
}
