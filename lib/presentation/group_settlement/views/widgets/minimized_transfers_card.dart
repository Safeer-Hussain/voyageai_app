import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../domain/entities/group_settlement.dart';
import '../../controllers/group_settlement_controller.dart';

class MinimizedTransfersCard extends StatelessWidget {
  final GroupSettlementController controller;
  final String tripId;

  const MinimizedTransfersCard({
    super.key,
    required this.controller,
    required this.tripId,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(() {
      final plan = controller.settlementPlan.value;
      final travelers = controller.travelers;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Minimized Settlement Graph Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.route, size: 18, color: colorScheme.secondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'MINIMAL CASH-FLOW SETTLEMENTS',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: colorScheme.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (plan == null || plan.minimizedTransfers.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              travelers.isEmpty
                                  ? 'Add travelers and expenses to calculate debt settlements.'
                                  : 'All expedition balances are reconciled. Zero transfers needed.',
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: plan.minimizedTransfers.map((transfer) {
                        return _buildTransferRow(
                          context: context,
                          transfer: transfer,
                          colorScheme: colorScheme,
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // N x N Bilateral Pairwise Debt Matrix Card
          if (plan != null && travelers.length >= 2)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.grid_on,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'PAIRWISE DEBT MATRIX (ROW OWES COLUMN)',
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
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Direct bilateral balances prior to minimum-edge cash-flow compression (${plan.naiveEdgeCount} pairwise -> ${plan.minimizedEdgeCount} minimal).',
                      style: TextStyle(
                        fontSize: 10,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildMatrixTable(
                      plan: plan,
                      travelers: travelers,
                      colorScheme: colorScheme,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }

  Widget _buildTransferRow({
    required BuildContext context,
    required MinimizedTransfer transfer,
    required ColorScheme colorScheme,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: colorScheme.errorContainer,
            child: Text(
              transfer.fromTraveler.avatarInitials,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: colorScheme.onErrorContainer,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        transfer.fromTraveler.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Icon(
                        Icons.arrow_forward,
                        size: 13,
                        color: colorScheme.primary,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        transfer.toTraveler.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${controller.formatDisplayAmount(transfer.amountUsd)} (USD ${transfer.amountUsd.toStringAsFixed(2)})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(
            onPressed: () => controller.recordMinimizedSettlement(
              tripId: tripId,
              transfer: transfer,
            ),
            icon: const Icon(Icons.check, size: 15),
            label: const Text(
              'Settle',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatrixTable({
    required GroupSettlementPlan plan,
    required List<GroupTraveler> travelers,
    required ColorScheme colorScheme,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const ClampingScrollPhysics(),
      child: Table(
        defaultColumnWidth: const FixedColumnWidth(78),
        border: TableBorder.all(
          color: colorScheme.outlineVariant,
          borderRadius: BorderRadius.circular(8),
        ),
        children: [
          TableRow(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
            ),
            children: [
              _matrixHeaderCell('FROM \\ TO', colorScheme),
              ...travelers.map(
                (col) => _matrixHeaderCell(col.avatarInitials, colorScheme),
              ),
            ],
          ),
          ...travelers.map((row) {
            return TableRow(
              children: [
                _matrixRowLabelCell(row.name.split(' ').first, colorScheme),
                ...travelers.map((col) {
                  if (row.id == col.id) {
                    return _matrixValueCell(
                      '--',
                      colorScheme.onSurfaceVariant,
                      colorScheme.surfaceContainerLow,
                    );
                  }
                  final owes = plan.bilateralOwes(row.id, col.id);
                  if (owes >= 0.01) {
                    return _matrixValueCell(
                      controller.formatDisplayAmount(owes),
                      colorScheme.onErrorContainer,
                      colorScheme.errorContainer.withAlpha(140),
                    );
                  }
                  return _matrixValueCell(
                    '0',
                    colorScheme.onSurfaceVariant,
                    colorScheme.surface,
                  );
                }),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _matrixHeaderCell(String label, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: colorScheme.primary,
        ),
      ),
    );
  }

  Widget _matrixRowLabelCell(String label, ColorScheme colorScheme) {
    return Container(
      color: colorScheme.surfaceContainerHighest.withAlpha(130),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _matrixValueCell(String text, Color textColor, Color bgColor) {
    return Container(
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
