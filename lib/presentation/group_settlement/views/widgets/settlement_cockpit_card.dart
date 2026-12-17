import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../domain/entities/group_settlement.dart';
import '../../controllers/group_settlement_controller.dart';

class SettlementCockpitCard extends StatelessWidget {
  final GroupSettlementController controller;
  final String tripId;
  final VoidCallback onAddTraveler;

  const SettlementCockpitCard({
    super.key,
    required this.controller,
    required this.tripId,
    required this.onAddTraveler,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(() {
      final plan = controller.settlementPlan.value;
      final currency = controller.displayCurrency.value;
      final selectedFilterId = controller.selectedTravelerFilterId.value;

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.groups_outlined,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'GROUP SETTLEMENT COCKPIT',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: currency,
                      isDense: true,
                      dropdownColor: colorScheme.surfaceContainerHighest,
                      items: AppConstants.supportedCurrencies.map((c) {
                        return DropdownMenuItem(
                          value: c,
                          child: Text(
                            c,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.primary,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          controller.setDisplayCurrency(val);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Summary metrics strip
              if (plan != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCol(
                        label: 'GROUP SPEND',
                        value: controller.formatDisplayAmount(
                          plan.totalGroupSpendUsd,
                        ),
                        valueColor: colorScheme.onSurface,
                        colorScheme: colorScheme,
                      ),
                    ),
                    Expanded(
                      child: _buildStatCol(
                        label: 'AVG / MEMBER',
                        value: controller.formatDisplayAmount(
                          plan.averagePerPersonUsd,
                        ),
                        valueColor: colorScheme.secondary,
                        colorScheme: colorScheme,
                      ),
                    ),
                    Expanded(
                      child: _buildStatCol(
                        label: 'UNSETTLED',
                        value: controller.formatDisplayAmount(
                          plan.totalOutstandingDebtUsd,
                        ),
                        valueColor: plan.isFullySettled
                            ? colorScheme.primary
                            : colorScheme.error,
                        colorScheme: colorScheme,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Optimization badge bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: plan.isFullySettled
                        ? colorScheme.primaryContainer
                        : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        plan.isFullySettled
                            ? Icons.verified_outlined
                            : Icons.auto_fix_high,
                        size: 16,
                        color: plan.isFullySettled
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          plan.isFullySettled
                              ? 'All expedition balances settled across ${controller.travelers.length} members.'
                              : plan.transactionsSaved > 0
                              ? 'Graph minimized: ${plan.naiveEdgeCount} pairwise edges compressed to ${plan.minimizedEdgeCount} transfers (-${plan.transactionsSaved}).'
                              : 'Optimal cash-flow plan: ${plan.minimizedEdgeCount} transfer${plan.minimizedEdgeCount == 1 ? '' : 's'} required.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: plan.isFullySettled
                                ? colorScheme.onPrimaryContainer
                                : colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Travelers roster header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'SQUAD NET BALANCES (${controller.travelers.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onAddTraveler,
                    icon: const Icon(Icons.person_add_alt_1, size: 15),
                    label: const Text(
                      'Add Member',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              if (plan == null || plan.summaries.isEmpty)
                _buildEmptySquad(colorScheme)
              else
                Column(
                  children: plan.summaries.map((summary) {
                    return _buildTravelerSummaryTile(
                      summary: summary,
                      isSelected: selectedFilterId == summary.traveler.id,
                      colorScheme: colorScheme,
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildStatCol({
    required String label,
    required String value,
    required Color valueColor,
    required ColorScheme colorScheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptySquad(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.group_add_outlined, size: 32, color: colorScheme.outline),
          const SizedBox(height: 8),
          Text(
            'No squad members configured for this trip yet.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: () => controller.initializeStarterSquad(tripId),
            icon: const Icon(Icons.auto_awesome, size: 16),
            label: const Text('Initialize Starter Squad'),
          ),
        ],
      ),
    );
  }

  Widget _buildTravelerSummaryTile({
    required TravelerBalanceSummary summary,
    required bool isSelected,
    required ColorScheme colorScheme,
  }) {
    final net = summary.netBalanceUsd;
    final isCreditor = net > 0.01;
    final isDebtor = net < -0.01;

    final Color badgeBg = isCreditor
        ? colorScheme.primaryContainer
        : isDebtor
        ? colorScheme.errorContainer
        : colorScheme.surfaceContainerHighest;
    final Color badgeFg = isCreditor
        ? colorScheme.onPrimaryContainer
        : isDebtor
        ? colorScheme.onErrorContainer
        : colorScheme.onSurfaceVariant;
    final String netText = isCreditor
        ? '+${controller.formatDisplayAmount(net)}'
        : isDebtor
        ? '-${controller.formatDisplayAmount(-net)}'
        : 'Settled';

    return InkWell(
      onTap: () => controller.setTravelerFilter(summary.traveler.id),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primaryContainer.withAlpha(75)
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? colorScheme.primary
                : colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: colorScheme.primary.withAlpha(35),
              child: Text(
                summary.traveler.avatarInitials,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.traveler.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    'Paid ${controller.formatDisplayAmount(summary.totalPaidUsd)} • Share ${controller.formatDisplayAmount(summary.totalOwedShareUsd)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                netText,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: badgeFg,
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.person_remove_outlined,
                size: 16,
                color: colorScheme.outline,
              ),
              visualDensity: VisualDensity.compact,
              tooltip: 'Remove Member',
              onPressed: () => controller.removeTraveler(summary.traveler.id),
            ),
          ],
        ),
      ),
    );
  }
}
