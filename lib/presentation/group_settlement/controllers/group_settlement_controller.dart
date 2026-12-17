import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/entities/group_settlement.dart';
import '../../../domain/repositories/group_settlement_repository.dart';

class GroupSettlementController extends GetxController {
  final GroupSettlementRepository _repository;
  final SharedPreferences _prefs;

  GroupSettlementController(this._repository, this._prefs);

  static const List<String> expenseCategories = [
    'Transport',
    'Stays',
    'Food',
    'Gear',
    'Permits',
  ];

  static const List<String> settlementMethods = [
    'Bank Transfer',
    'Cash',
    'Wise / Revolut',
    'Card Offset',
  ];

  final RxString activeTripId = ''.obs;
  final RxList<GroupTraveler> travelers = <GroupTraveler>[].obs;
  final RxList<GroupSharedExpense> sharedExpenses = <GroupSharedExpense>[].obs;
  final RxList<SettlementPayment> settlementPayments =
      <SettlementPayment>[].obs;
  final Rxn<GroupSettlementPlan> settlementPlan = Rxn<GroupSettlementPlan>();

  final RxString displayCurrency = 'USD'.obs;
  final RxnString selectedTravelerFilterId = RxnString();
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    final savedCurrency = _prefs.getString(AppConstants.keyBaseCurrency);
    if (savedCurrency != null &&
        AppConstants.supportedCurrencies.contains(savedCurrency)) {
      displayCurrency.value = savedCurrency;
    }
    recomputePlan();
  }

  Future<void> loadTripData(String tripId) async {
    activeTripId.value = tripId;
    selectedTravelerFilterId.value = null;
    isLoading.value = true;
    try {
      final results = await Future.wait([
        _repository.getTravelersForTrip(tripId),
        _repository.getGroupExpensesForTrip(tripId),
        _repository.getSettlementPaymentsForTrip(tripId),
      ]);

      travelers.assignAll(results[0] as List<GroupTraveler>);
      sharedExpenses.assignAll(results[1] as List<GroupSharedExpense>);
      settlementPayments.assignAll(results[2] as List<SettlementPayment>);
      recomputePlan();
    } finally {
      isLoading.value = false;
    }
  }

  void recomputePlan() {
    settlementPlan.value = DebtMinimizationEngine.computePlan(
      travelers: travelers.toList(),
      expenses: sharedExpenses.toList(),
      settlements: settlementPayments.toList(),
    );
  }

  void setDisplayCurrency(String code) {
    if (!AppConstants.supportedCurrencies.contains(code)) return;
    displayCurrency.value = code;
    _prefs.setString(AppConstants.keyBaseCurrency, code);
  }

  void setTravelerFilter(String? travelerId) {
    if (selectedTravelerFilterId.value == travelerId) {
      selectedTravelerFilterId.value = null;
    } else {
      selectedTravelerFilterId.value = travelerId;
    }
  }

  double convertUsdToDisplay(double amountUsd) {
    return CurrencyFormatter.convert(
      amount: amountUsd,
      fromCurrency: 'USD',
      toCurrency: displayCurrency.value,
    );
  }

  String formatDisplayAmount(double amountUsd) {
    final converted = convertUsdToDisplay(amountUsd);
    return CurrencyFormatter.format(converted, displayCurrency.value);
  }

  String travelerNameById(String travelerId) {
    for (final t in travelers) {
      if (t.id == travelerId) return t.name;
    }
    return 'Unknown Member';
  }

  Future<void> initializeStarterSquad(String tripId) async {
    final starter = [
      GroupTraveler(
        id: 'trav_${tripId}_1',
        tripId: tripId,
        name: 'Safeer Hussain',
        role: 'Expedition Lead',
        avatarInitials: 'SH',
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
      GroupTraveler(
        id: 'trav_${tripId}_2',
        tripId: tripId,
        name: 'Tariq Mahmood',
        role: 'Field Navigator',
        avatarInitials: 'TM',
        createdAt: DateTime.now().millisecondsSinceEpoch + 1,
      ),
    ];

    for (final t in starter) {
      travelers.add(t);
      await _repository.addTraveler(t);
    }
    travelers.refresh();
    recomputePlan();

    AppFeedback.showSuccess(
      title: 'Squad Initialized',
      message: 'Added default expedition squad for shared expense splitting.',
    );
  }

  Future<bool> addTraveler({
    required String tripId,
    required String name,
    required String role,
  }) async {
    final cleanName = name.trim();
    final cleanRole = role.trim().isEmpty ? 'Expedition Member' : role.trim();
    if (cleanName.isEmpty) {
      AppFeedback.showWarning(
        title: 'Validation Error',
        message: 'Traveler name cannot be empty.',
      );
      return false;
    }

    final traveler = GroupTraveler(
      id: 'trav_${DateTime.now().microsecondsSinceEpoch}',
      tripId: tripId,
      name: cleanName,
      role: cleanRole,
      avatarInitials: GroupTraveler.deriveInitials(cleanName),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );

    travelers.add(traveler);
    travelers.refresh();
    await _repository.addTraveler(traveler);
    recomputePlan();

    AppFeedback.showSuccess(
      title: 'Traveler Added',
      message: '$cleanName joined the expedition split group.',
    );
    return true;
  }

  Future<bool> removeTraveler(String travelerId) async {
    final isReferencedInExpenses = sharedExpenses.any(
      (e) =>
          e.paidByTravelerId == travelerId ||
          (e.participantSharesUsd[travelerId] ?? 0.0) > 0.0,
    );
    final isReferencedInSettlements = settlementPayments.any(
      (s) => s.fromTravelerId == travelerId || s.toTravelerId == travelerId,
    );

    if (isReferencedInExpenses || isReferencedInSettlements) {
      AppFeedback.showWarning(
        title: 'Member Has Active Entries',
        message: 'Remove expenses or settlements involving this member before removing.',
      );
      return false;
    }

    travelers.removeWhere((t) => t.id == travelerId);
    if (selectedTravelerFilterId.value == travelerId) {
      selectedTravelerFilterId.value = null;
    }
    travelers.refresh();
    await _repository.deleteTraveler(travelerId);
    recomputePlan();

    AppFeedback.showInfo(
      title: 'Member Removed',
      message: 'Traveler removed from the group roster.',
    );
    return true;
  }

  Future<bool> addEqualSharedExpense({
    required String tripId,
    required String title,
    required String category,
    required String paidByTravelerId,
    required double originalAmount,
    required String currencyCode,
    required List<String> participantIds,
  }) async {
    if (title.trim().isEmpty || originalAmount <= 0 || participantIds.isEmpty) {
      AppFeedback.showWarning(
        title: 'Invalid Expense',
        message: 'Enter a valid title, positive amount, and participants.',
      );
      return false;
    }

    final amountUsd = _roundTwoDecimals(
      CurrencyFormatter.convert(
        amount: originalAmount,
        fromCurrency: currencyCode,
        toCurrency: 'USD',
      ),
    );

    final sharesUsd = GroupSharedExpense.buildEqualShares(
      totalUsd: amountUsd,
      travelerIds: participantIds,
    );

    final expense = GroupSharedExpense(
      id: 'gexp_${DateTime.now().microsecondsSinceEpoch}',
      tripId: tripId,
      title: title.trim(),
      category: category,
      paidByTravelerId: paidByTravelerId,
      originalAmount: originalAmount,
      currencyCode: currencyCode,
      amountUsd: amountUsd,
      splitMode: SplitMode.equal,
      participantSharesUsd: sharesUsd,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );

    sharedExpenses.insert(0, expense);
    sharedExpenses.refresh();
    await _repository.addGroupExpense(expense);
    recomputePlan();

    AppFeedback.showSuccess(
      title: 'Group Expense Logged',
      message:
          '${expense.title} split equally among ${participantIds.length} travelers.',
    );
    return true;
  }

  Future<bool> addExactSharedExpense({
    required String tripId,
    required String title,
    required String category,
    required String paidByTravelerId,
    required double originalAmount,
    required String currencyCode,
    required Map<String, double> participantSharesOriginal,
  }) async {
    if (title.trim().isEmpty ||
        originalAmount <= 0 ||
        participantSharesOriginal.isEmpty) {
      AppFeedback.showWarning(
        title: 'Invalid Split',
        message: 'Provide a valid title, total, and participant shares.',
      );
      return false;
    }

    final sumOriginal = participantSharesOriginal.values.fold<double>(
      0.0,
      (sum, v) => sum + v,
    );
    if ((sumOriginal - originalAmount).abs() > 0.05) {
      AppFeedback.showWarning(
        title: 'Split Mismatch',
        message:
            'Individual shares (${sumOriginal.toStringAsFixed(2)}) must match total (${originalAmount.toStringAsFixed(2)}).',
      );
      return false;
    }

    final totalUsd = _roundTwoDecimals(
      CurrencyFormatter.convert(
        amount: originalAmount,
        fromCurrency: currencyCode,
        toCurrency: 'USD',
      ),
    );

    final Map<String, double> sharesUsd = {};
    double assignedUsd = 0.0;
    final entries = participantSharesOriginal.entries
        .where((e) => e.value > 0)
        .toList();

    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      if (i == entries.length - 1) {
        sharesUsd[entry.key] = _roundTwoDecimals(totalUsd - assignedUsd);
      } else {
        final usd = _roundTwoDecimals(
          CurrencyFormatter.convert(
            amount: entry.value,
            fromCurrency: currencyCode,
            toCurrency: 'USD',
          ),
        );
        sharesUsd[entry.key] = usd;
        assignedUsd += usd;
      }
    }

    final expense = GroupSharedExpense(
      id: 'gexp_${DateTime.now().microsecondsSinceEpoch}',
      tripId: tripId,
      title: title.trim(),
      category: category,
      paidByTravelerId: paidByTravelerId,
      originalAmount: originalAmount,
      currencyCode: currencyCode,
      amountUsd: totalUsd,
      splitMode: SplitMode.exact,
      participantSharesUsd: sharesUsd,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );

    sharedExpenses.insert(0, expense);
    sharedExpenses.refresh();
    await _repository.addGroupExpense(expense);
    recomputePlan();

    AppFeedback.showSuccess(
      title: 'Exact Split Logged',
      message: '${expense.title} recorded with custom share breakdown.',
    );
    return true;
  }

  Future<void> deleteSharedExpense(String expenseId) async {
    sharedExpenses.removeWhere((e) => e.id == expenseId);
    sharedExpenses.refresh();
    await _repository.deleteGroupExpense(expenseId);
    recomputePlan();

    AppFeedback.showInfo(
      title: 'Expense Deleted',
      message: 'Shared expense removed and settlement graph recalculated.',
    );
  }

  Future<void> recordMinimizedSettlement({
    required String tripId,
    required MinimizedTransfer transfer,
    String method = 'Bank Transfer',
    String note = '',
  }) async {
    final payment = SettlementPayment(
      id: 'gstl_${DateTime.now().microsecondsSinceEpoch}',
      tripId: tripId,
      fromTravelerId: transfer.fromTraveler.id,
      toTravelerId: transfer.toTraveler.id,
      amountUsd: transfer.amountUsd,
      method: method,
      note: note.trim().isEmpty
          ? 'Optimal graph settlement: ${transfer.fromTraveler.name} -> ${transfer.toTraveler.name}'
          : note.trim(),
      settledAt: DateTime.now().millisecondsSinceEpoch,
    );

    settlementPayments.insert(0, payment);
    settlementPayments.refresh();
    await _repository.addSettlementPayment(payment);
    recomputePlan();

    AppFeedback.showSuccess(
      title: 'Debt Settled',
      message:
          '${transfer.fromTraveler.name} settled ${formatDisplayAmount(transfer.amountUsd)} with ${transfer.toTraveler.name}.',
    );
  }

  Future<void> deleteSettlementPayment(String paymentId) async {
    settlementPayments.removeWhere((p) => p.id == paymentId);
    settlementPayments.refresh();
    await _repository.deleteSettlementPayment(paymentId);
    recomputePlan();

    AppFeedback.showInfo(
      title: 'Settlement Reverted',
      message: 'Settlement record removed and balances restored.',
    );
  }

  List<GroupSharedExpense> get filteredExpenses {
    final filterId = selectedTravelerFilterId.value;
    if (filterId == null) return sharedExpenses;
    return sharedExpenses.where((exp) {
      return exp.paidByTravelerId == filterId ||
          (exp.participantSharesUsd[filterId] ?? 0.0) > 0.0;
    }).toList();
  }

  String generateReadableSettlementSummary() {
    final plan = settlementPlan.value;
    if (plan == null || travelers.isEmpty) {
      return 'VoyageAI Group Settlement Matrix: No active travelers.';
    }

    final buffer = StringBuffer();
    buffer.writeln('VOYAGEAI COLLABORATIVE EXPENSE SETTLEMENT MATRIX');
    buffer.writeln('Display Currency: ${displayCurrency.value}');
    buffer.writeln(
      'Total Group Spend: ${formatDisplayAmount(plan.totalGroupSpendUsd)}',
    );
    buffer.writeln(
      'Average Per Traveler: ${formatDisplayAmount(plan.averagePerPersonUsd)}',
    );
    buffer.writeln(
      'Cash Flow Optimization: ${plan.naiveEdgeCount} pairwise edges minimized to ${plan.minimizedEdgeCount} transfers',
    );
    buffer.writeln('');
    buffer.writeln('NET BALANCES BY TRAVELER:');
    for (final s in plan.summaries) {
      final status = s.netBalanceUsd > 0.01
          ? 'OWED ${formatDisplayAmount(s.netBalanceUsd)}'
          : s.netBalanceUsd < -0.01
          ? 'OWES ${formatDisplayAmount(-s.netBalanceUsd)}'
          : 'SETTLED';
      buffer.writeln(
        '- ${s.traveler.name}: Paid ${formatDisplayAmount(s.totalPaidUsd)} | Share ${formatDisplayAmount(s.totalOwedShareUsd)} | Net: $status',
      );
    }
    buffer.writeln('');
    buffer.writeln('RECOMMENDED MINIMAL SETTLEMENT TRANSFERS:');
    if (plan.minimizedTransfers.isEmpty) {
      buffer.writeln('- All expedition balances are fully settled.');
    } else {
      for (final t in plan.minimizedTransfers) {
        buffer.writeln(
          '- ${t.fromTraveler.name} -> ${t.toTraveler.name}: ${formatDisplayAmount(t.amountUsd)}',
        );
      }
    }
    return buffer.toString().trim();
  }

  void copySummaryToClipboard() {
    final summary = generateReadableSettlementSummary();
    Clipboard.setData(ClipboardData(text: summary));
    AppFeedback.showSuccess(
      title: 'Settlement Summary Copied',
      message: 'Copied balance matrix and transfer plan to clipboard.',
    );
  }

  double _roundTwoDecimals(double value) {
    return (value * 100).roundToDouble() / 100.0;
  }
}
