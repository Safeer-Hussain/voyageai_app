import 'dart:convert';
import 'dart:math';

enum SplitMode { equal, exact }

class GroupTraveler {
  final String id;
  final String tripId;
  final String name;
  final String role;
  final String avatarInitials;
  final int createdAt;

  const GroupTraveler({
    required this.id,
    required this.tripId,
    required this.name,
    required this.role,
    required this.avatarInitials,
    required this.createdAt,
  });

  static String deriveInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TR';
    if (parts.length == 1) {
      return parts.first.substring(0, min(2, parts.first.length)).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  GroupTraveler copyWith({
    String? id,
    String? tripId,
    String? name,
    String? role,
    String? avatarInitials,
    int? createdAt,
  }) {
    return GroupTraveler(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      name: name ?? this.name,
      role: role ?? this.role,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trip_id': tripId,
      'name': name,
      'role': role,
      'avatar_initials': avatarInitials,
      'created_at': createdAt,
    };
  }

  factory GroupTraveler.fromMap(Map<String, dynamic> map) {
    final name = map['name'] as String;
    return GroupTraveler(
      id: map['id'] as String,
      tripId: map['trip_id'] as String,
      name: name,
      role: map['role'] as String? ?? 'Expedition Member',
      avatarInitials: map['avatar_initials'] as String? ?? deriveInitials(name),
      createdAt: (map['created_at'] as num? ?? 0).toInt(),
    );
  }
}

class GroupSharedExpense {
  final String id;
  final String tripId;
  final String title;
  final String category;
  final String paidByTravelerId;
  final double originalAmount;
  final String currencyCode;
  final double amountUsd;
  final SplitMode splitMode;
  final Map<String, double> participantSharesUsd;
  final int createdAt;

  const GroupSharedExpense({
    required this.id,
    required this.tripId,
    required this.title,
    required this.category,
    required this.paidByTravelerId,
    required this.originalAmount,
    required this.currencyCode,
    required this.amountUsd,
    required this.splitMode,
    required this.participantSharesUsd,
    required this.createdAt,
  });

  /// Distributes [totalUsd] across [travelerIds] using largest-remainder
  /// cent allocation so participant shares sum exactly to [totalUsd].
  static Map<String, double> buildEqualShares({
    required double totalUsd,
    required List<String> travelerIds,
  }) {
    if (travelerIds.isEmpty) return {};
    final totalCents = (totalUsd * 100).round();
    final count = travelerIds.length;
    final baseCents = totalCents ~/ count;
    final remainderCents = totalCents % count;

    final Map<String, double> shares = {};
    for (int i = 0; i < count; i++) {
      final cents = baseCents + (i < remainderCents ? 1 : 0);
      shares[travelerIds[i]] = cents / 100.0;
    }
    return shares;
  }

  GroupSharedExpense copyWith({
    String? id,
    String? tripId,
    String? title,
    String? category,
    String? paidByTravelerId,
    double? originalAmount,
    String? currencyCode,
    double? amountUsd,
    SplitMode? splitMode,
    Map<String, double>? participantSharesUsd,
    int? createdAt,
  }) {
    return GroupSharedExpense(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      title: title ?? this.title,
      category: category ?? this.category,
      paidByTravelerId: paidByTravelerId ?? this.paidByTravelerId,
      originalAmount: originalAmount ?? this.originalAmount,
      currencyCode: currencyCode ?? this.currencyCode,
      amountUsd: amountUsd ?? this.amountUsd,
      splitMode: splitMode ?? this.splitMode,
      participantSharesUsd: participantSharesUsd ?? this.participantSharesUsd,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trip_id': tripId,
      'title': title,
      'category': category,
      'paid_by_traveler_id': paidByTravelerId,
      'original_amount': originalAmount,
      'currency_code': currencyCode,
      'amount_usd': amountUsd,
      'split_mode': splitMode.name,
      'shares_json': jsonEncode(participantSharesUsd),
      'created_at': createdAt,
    };
  }

  factory GroupSharedExpense.fromMap(Map<String, dynamic> map) {
    final rawShares = map['shares_json'];
    final Map<String, double> parsedShares = {};
    if (rawShares is String && rawShares.isNotEmpty) {
      final decoded = jsonDecode(rawShares);
      if (decoded is Map<String, dynamic>) {
        for (final entry in decoded.entries) {
          parsedShares[entry.key] = (entry.value as num).toDouble();
        }
      }
    }

    return GroupSharedExpense(
      id: map['id'] as String,
      tripId: map['trip_id'] as String,
      title: map['title'] as String,
      category: map['category'] as String? ?? 'Food',
      paidByTravelerId: map['paid_by_traveler_id'] as String,
      originalAmount: (map['original_amount'] as num).toDouble(),
      currencyCode: map['currency_code'] as String,
      amountUsd: (map['amount_usd'] as num).toDouble(),
      splitMode: SplitMode.values.firstWhere(
        (m) => m.name == map['split_mode'],
        orElse: () => SplitMode.equal,
      ),
      participantSharesUsd: parsedShares,
      createdAt: (map['created_at'] as num? ?? 0).toInt(),
    );
  }
}

class SettlementPayment {
  final String id;
  final String tripId;
  final String fromTravelerId;
  final String toTravelerId;
  final double amountUsd;
  final String method;
  final String note;
  final int settledAt;

  const SettlementPayment({
    required this.id,
    required this.tripId,
    required this.fromTravelerId,
    required this.toTravelerId,
    required this.amountUsd,
    required this.method,
    required this.note,
    required this.settledAt,
  });

  SettlementPayment copyWith({
    String? id,
    String? tripId,
    String? fromTravelerId,
    String? toTravelerId,
    double? amountUsd,
    String? method,
    String? note,
    int? settledAt,
  }) {
    return SettlementPayment(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      fromTravelerId: fromTravelerId ?? this.fromTravelerId,
      toTravelerId: toTravelerId ?? this.toTravelerId,
      amountUsd: amountUsd ?? this.amountUsd,
      method: method ?? this.method,
      note: note ?? this.note,
      settledAt: settledAt ?? this.settledAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trip_id': tripId,
      'from_traveler_id': fromTravelerId,
      'to_traveler_id': toTravelerId,
      'amount_usd': amountUsd,
      'method': method,
      'note': note,
      'settled_at': settledAt,
    };
  }

  factory SettlementPayment.fromMap(Map<String, dynamic> map) {
    return SettlementPayment(
      id: map['id'] as String,
      tripId: map['trip_id'] as String,
      fromTravelerId: map['from_traveler_id'] as String,
      toTravelerId: map['to_traveler_id'] as String,
      amountUsd: (map['amount_usd'] as num).toDouble(),
      method: map['method'] as String? ?? 'Bank Transfer',
      note: map['note'] as String? ?? '',
      settledAt: (map['settled_at'] as num? ?? 0).toInt(),
    );
  }
}

class TravelerBalanceSummary {
  final GroupTraveler traveler;
  final double totalPaidUsd;
  final double totalOwedShareUsd;
  final double settlementsPaidUsd;
  final double settlementsReceivedUsd;
  final double netBalanceUsd;

  const TravelerBalanceSummary({
    required this.traveler,
    required this.totalPaidUsd,
    required this.totalOwedShareUsd,
    required this.settlementsPaidUsd,
    required this.settlementsReceivedUsd,
    required this.netBalanceUsd,
  });
}

class MinimizedTransfer {
  final GroupTraveler fromTraveler;
  final GroupTraveler toTraveler;
  final double amountUsd;

  const MinimizedTransfer({
    required this.fromTraveler,
    required this.toTraveler,
    required this.amountUsd,
  });
}

class PairwiseDebtEdge {
  final GroupTraveler fromTraveler;
  final GroupTraveler toTraveler;
  final double amountUsd;

  const PairwiseDebtEdge({
    required this.fromTraveler,
    required this.toTraveler,
    required this.amountUsd,
  });
}

class GroupSettlementPlan {
  final List<TravelerBalanceSummary> summaries;
  final List<MinimizedTransfer> minimizedTransfers;
  final List<PairwiseDebtEdge> pairwiseEdges;
  final Map<String, double> bilateralMatrixUsd;
  final double totalGroupSpendUsd;
  final double averagePerPersonUsd;
  final double totalSettledUsd;
  final double totalOutstandingDebtUsd;
  final int naiveEdgeCount;
  final int minimizedEdgeCount;
  final int transactionsSaved;

  const GroupSettlementPlan({
    required this.summaries,
    required this.minimizedTransfers,
    required this.pairwiseEdges,
    required this.bilateralMatrixUsd,
    required this.totalGroupSpendUsd,
    required this.averagePerPersonUsd,
    required this.totalSettledUsd,
    required this.totalOutstandingDebtUsd,
    required this.naiveEdgeCount,
    required this.minimizedEdgeCount,
    required this.transactionsSaved,
  });

  double bilateralOwes(String fromId, String toId) {
    return bilateralMatrixUsd['${fromId}_$toId'] ?? 0.0;
  }

  bool get isFullySettled => totalOutstandingDebtUsd < 0.01;
}

/// Pure mathematical Min-Cash-Flow & Bilateral Matrix settlement engine.
class DebtMinimizationEngine {
  static const double _epsilon = 0.005;

  static GroupSettlementPlan computePlan({
    required List<GroupTraveler> travelers,
    required List<GroupSharedExpense> expenses,
    required List<SettlementPayment> settlements,
  }) {
    if (travelers.isEmpty) {
      return const GroupSettlementPlan(
        summaries: [],
        minimizedTransfers: [],
        pairwiseEdges: [],
        bilateralMatrixUsd: {},
        totalGroupSpendUsd: 0.0,
        averagePerPersonUsd: 0.0,
        totalSettledUsd: 0.0,
        totalOutstandingDebtUsd: 0.0,
        naiveEdgeCount: 0,
        minimizedEdgeCount: 0,
        transactionsSaved: 0,
      );
    }

    final travelerById = <String, GroupTraveler>{
      for (final t in travelers) t.id: t,
    };

    final paidByTraveler = <String, double>{for (final t in travelers) t.id: 0};
    final shareByTraveler = <String, double>{
      for (final t in travelers) t.id: 0,
    };
    final stlPaidByTraveler = <String, double>{
      for (final t in travelers) t.id: 0,
    };
    final stlRecvByTraveler = <String, double>{
      for (final t in travelers) t.id: 0,
    };

    // Raw directed debts: bilateralRaw['debtor_creditor'] = amount owed
    final bilateralRaw = <String, double>{};
    double totalGroupSpend = 0.0;

    for (final exp in expenses) {
      if (!travelerById.containsKey(exp.paidByTravelerId)) {
        continue;
      }
      totalGroupSpend += exp.amountUsd;
      paidByTraveler[exp.paidByTravelerId] =
          (paidByTraveler[exp.paidByTravelerId] ?? 0.0) + exp.amountUsd;

      for (final entry in exp.participantSharesUsd.entries) {
        final participantId = entry.key;
        final share = entry.value;
        if (!travelerById.containsKey(participantId)) {
          continue;
        }
        shareByTraveler[participantId] =
            (shareByTraveler[participantId] ?? 0.0) + share;

        if (participantId != exp.paidByTravelerId && share > 0) {
          final key = '${participantId}_${exp.paidByTravelerId}';
          bilateralRaw[key] = (bilateralRaw[key] ?? 0.0) + share;
        }
      }
    }

    double totalSettled = 0.0;
    for (final stl in settlements) {
      if (!travelerById.containsKey(stl.fromTravelerId) ||
          !travelerById.containsKey(stl.toTravelerId)) {
        continue;
      }
      totalSettled += stl.amountUsd;
      stlPaidByTraveler[stl.fromTravelerId] =
          (stlPaidByTraveler[stl.fromTravelerId] ?? 0.0) + stl.amountUsd;
      stlRecvByTraveler[stl.toTravelerId] =
          (stlRecvByTraveler[stl.toTravelerId] ?? 0.0) + stl.amountUsd;

      // Settlement reduces what 'from' owes 'to' (or creates opposite credit)
      final forwardKey = '${stl.fromTravelerId}_${stl.toTravelerId}';
      bilateralRaw[forwardKey] =
          (bilateralRaw[forwardKey] ?? 0.0) - stl.amountUsd;
    }

    // Build netted N x N bilateral matrix and naive edge list
    final Map<String, double> bilateralMatrix = {};
    final List<PairwiseDebtEdge> pairwiseEdges = [];
    for (int i = 0; i < travelers.length; i++) {
      for (int j = i + 1; j < travelers.length; j++) {
        final a = travelers[i];
        final b = travelers[j];
        final aOwesB = bilateralRaw['${a.id}_${b.id}'] ?? 0.0;
        final bOwesA = bilateralRaw['${b.id}_${a.id}'] ?? 0.0;
        final net = aOwesB - bOwesA;
        if (net > _epsilon) {
          final rounded = _roundTwoDecimals(net);
          bilateralMatrix['${a.id}_${b.id}'] = rounded;
          pairwiseEdges.add(
            PairwiseDebtEdge(
              fromTraveler: a,
              toTraveler: b,
              amountUsd: rounded,
            ),
          );
        } else if (net < -_epsilon) {
          final rounded = _roundTwoDecimals(-net);
          bilateralMatrix['${b.id}_${a.id}'] = rounded;
          pairwiseEdges.add(
            PairwiseDebtEdge(
              fromTraveler: b,
              toTraveler: a,
              amountUsd: rounded,
            ),
          );
        }
      }
    }

    // Build net balance summaries per traveler
    final summaries = <TravelerBalanceSummary>[];
    final workingBalances = <_MutableTravelerBalance>[];

    for (final t in travelers) {
      final paid = paidByTraveler[t.id] ?? 0.0;
      final owed = shareByTraveler[t.id] ?? 0.0;
      final stlPaid = stlPaidByTraveler[t.id] ?? 0.0;
      final stlRecv = stlRecvByTraveler[t.id] ?? 0.0;
      final net = _roundTwoDecimals((paid - owed) + (stlPaid - stlRecv));

      summaries.add(
        TravelerBalanceSummary(
          traveler: t,
          totalPaidUsd: _roundTwoDecimals(paid),
          totalOwedShareUsd: _roundTwoDecimals(owed),
          settlementsPaidUsd: _roundTwoDecimals(stlPaid),
          settlementsReceivedUsd: _roundTwoDecimals(stlRecv),
          netBalanceUsd: net,
        ),
      );

      if (net.abs() >= _epsilon) {
        workingBalances.add(_MutableTravelerBalance(traveler: t, balance: net));
      }
    }

    // Greedy Min-Cash-Flow Minimization:
    // Step 1: Match exact canceling pairs first (debtor == -creditor) to minimize edges further
    final minimizedTransfers = <MinimizedTransfer>[];
    final debtors = workingBalances
        .where((b) => b.balance < -_epsilon)
        .map(
          (b) => _MutableTravelerBalance(
            traveler: b.traveler,
            balance: -b.balance,
          ),
        )
        .toList();
    final creditors = workingBalances
        .where((b) => b.balance > _epsilon)
        .map(
          (b) =>
              _MutableTravelerBalance(traveler: b.traveler, balance: b.balance),
        )
        .toList();

    for (final d in debtors) {
      if (d.balance < _epsilon) continue;
      for (final c in creditors) {
        if (c.balance < _epsilon) continue;
        if ((d.balance - c.balance).abs() < 0.01) {
          final amt = _roundTwoDecimals((d.balance + c.balance) / 2.0);
          if (amt >= 0.01) {
            minimizedTransfers.add(
              MinimizedTransfer(
                fromTraveler: d.traveler,
                toTraveler: c.traveler,
                amountUsd: amt,
              ),
            );
          }
          d.balance = 0.0;
          c.balance = 0.0;
          break;
        }
      }
    }

    // Step 2: Dynamically greedily settle largest remaining debtor against largest creditor
    while (true) {
      debtors.sort((a, b) => b.balance.compareTo(a.balance));
      creditors.sort((a, b) => b.balance.compareTo(a.balance));

      if (debtors.isEmpty ||
          creditors.isEmpty ||
          debtors.first.balance < _epsilon ||
          creditors.first.balance < _epsilon) {
        break;
      }

      final topDebtor = debtors.first;
      final topCreditor = creditors.first;
      final settleAmount = _roundTwoDecimals(
        min(topDebtor.balance, topCreditor.balance),
      );

      if (settleAmount < 0.01) {
        break;
      }

      minimizedTransfers.add(
        MinimizedTransfer(
          fromTraveler: topDebtor.traveler,
          toTraveler: topCreditor.traveler,
          amountUsd: settleAmount,
        ),
      );

      topDebtor.balance = _roundTwoDecimals(topDebtor.balance - settleAmount);
      topCreditor.balance = _roundTwoDecimals(
        topCreditor.balance - settleAmount,
      );
    }

    final totalOutstandingDebt = _roundTwoDecimals(
      minimizedTransfers.fold<double>(0.0, (sum, t) => sum + t.amountUsd),
    );
    final naiveCount = pairwiseEdges.length;
    final minimizedCount = minimizedTransfers.length;
    final saved = max(0, naiveCount - minimizedCount);

    return GroupSettlementPlan(
      summaries: summaries,
      minimizedTransfers: minimizedTransfers,
      pairwiseEdges: pairwiseEdges,
      bilateralMatrixUsd: bilateralMatrix,
      totalGroupSpendUsd: _roundTwoDecimals(totalGroupSpend),
      averagePerPersonUsd: travelers.isEmpty
          ? 0.0
          : _roundTwoDecimals(totalGroupSpend / travelers.length),
      totalSettledUsd: _roundTwoDecimals(totalSettled),
      totalOutstandingDebtUsd: totalOutstandingDebt,
      naiveEdgeCount: naiveCount,
      minimizedEdgeCount: minimizedCount,
      transactionsSaved: saved,
    );
  }

  static double _roundTwoDecimals(double value) {
    return (value * 100).roundToDouble() / 100.0;
  }
}

class _MutableTravelerBalance {
  final GroupTraveler traveler;
  double balance;

  _MutableTravelerBalance({required this.traveler, required this.balance});
}
