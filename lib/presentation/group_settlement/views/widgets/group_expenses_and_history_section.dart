import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/entities/group_settlement.dart';
import '../../controllers/group_settlement_controller.dart';

class GroupExpensesAndHistorySection extends StatelessWidget {
  final GroupSettlementController controller;

  const GroupExpensesAndHistorySection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(() {
      final filteredExpenses = controller.filteredExpenses;
      final settlements = controller.settlementPayments;
      final filterId = controller.selectedTravelerFilterId.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Shared Expenses List Header
          Row(
            children: [
              Expanded(
                child: Text(
                  filterId == null
                      ? 'SHARED EXPEDITION EXPENSES (${filteredExpenses.length})'
                      : 'EXPENSES FOR ${controller.travelerNameById(filterId).toUpperCase()} (${filteredExpenses.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: colorScheme.primary,
                  ),
                ),
              ),
              if (filterId != null)
                TextButton(
                  onPressed: () => controller.setTravelerFilter(null),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(
                    'Clear Filter',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (filteredExpenses.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 32,
                      color: colorScheme.outline,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No shared group expenses recorded for this filter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: filteredExpenses.map((exp) {
                final payerName = controller.travelerNameById(
                  exp.paidByTravelerId,
                );
                final splitCount = exp.participantSharesUsd.length;
                final splitTag = exp.splitMode == SplitMode.equal
                    ? 'Equal ($splitCount)'
                    : 'Exact ($splitCount)';

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      child: Icon(
                        _iconForCategory(exp.category),
                        size: 18,
                        color: colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      exp.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      'Paid by $payerName • $splitTag • Orig ${CurrencyFormatter.format(exp.originalAmount, exp.currencyCode)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          controller.formatDisplayAmount(exp.amountUsd),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: colorScheme.secondary,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: colorScheme.outline,
                          ),
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              controller.deleteSharedExpense(exp.id),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 14),

          // Settlement History Section
          Text(
            'RECORDED SETTLEMENTS (${settlements.length})',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 8),

          if (settlements.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Text(
                'No completed settlement transfers logged yet. Tap Settle on any recommended transfer above.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            Column(
              children: settlements.map((stl) {
                final fromName = controller.travelerNameById(
                  stl.fromTravelerId,
                );
                final toName = controller.travelerNameById(stl.toTravelerId);

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: colorScheme.primaryContainer,
                      child: Icon(
                        Icons.paid_outlined,
                        size: 18,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    title: Text(
                      '$fromName paid $toName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      '${stl.method} • ${stl.note}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          controller.formatDisplayAmount(stl.amountUsd),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: colorScheme.primary,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.undo,
                            size: 18,
                            color: colorScheme.outline,
                          ),
                          tooltip: 'Revert Settlement',
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              controller.deleteSettlementPayment(stl.id),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      );
    });
  }

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'Transport':
        return Icons.directions_car;
      case 'Stays':
        return Icons.hotel;
      case 'Food':
        return Icons.restaurant;
      case 'Gear':
        return Icons.backpack;
      case 'Permits':
        return Icons.verified_user_outlined;
      default:
        return Icons.receipt_long;
    }
  }
}
