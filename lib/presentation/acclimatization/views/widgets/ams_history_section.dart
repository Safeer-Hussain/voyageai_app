import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../domain/entities/acclimatization.dart';
import '../../controllers/acclimatization_controller.dart';

class AmsHistorySection extends StatelessWidget {
  final AcclimatizationController controller;

  const AmsHistorySection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(() {
      final selectedFilter = controller.selectedSeverityFilter.value;
      final items = controller.filteredCheckIns;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'CHECKPOINT TELEMETRY LOG (${items.length})',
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
          const SizedBox(height: 8),
          // Filter Strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            child: Row(
              children: [
                _buildFilterChip(
                  label: 'All',
                  isSelected: selectedFilter == null,
                  onTap: () => controller.setSeverityFilter(null),
                  colorScheme: colorScheme,
                ),
                const SizedBox(width: 6),
                ...AmsSeverity.values.map((sev) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: _buildFilterChip(
                      label: sev.label,
                      isSelected: selectedFilter == sev,
                      onTap: () => controller.setSeverityFilter(sev),
                      colorScheme: colorScheme,
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 22,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.monitor_heart_outlined,
                      size: 32,
                      color: colorScheme.outline,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No altitude check-ins match this filter.',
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
              children: items.map((entry) {
                return _buildCheckInCard(entry, colorScheme);
              }).toList(),
            ),
        ],
      );
    });
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required ColorScheme colorScheme,
  }) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isSelected
              ? colorScheme.onPrimary
              : colorScheme.onSurfaceVariant,
        ),
      ),
      selected: isSelected,
      showCheckmark: false,
      selectedColor: colorScheme.primary,
      backgroundColor: colorScheme.surfaceContainerLow,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => onTap(),
    );
  }

  Widget _buildCheckInCard(
    AcclimatizationCheckIn entry,
    ColorScheme colorScheme,
  ) {
    final severity = entry.amsSeverity;
    final isDanger =
        severity == AmsSeverity.emergency || severity == AmsSeverity.severe;
    final isWarn =
        severity == AmsSeverity.moderate || severity == AmsSeverity.mild;

    final Color badgeBg = isDanger
        ? colorScheme.errorContainer
        : isWarn
        ? colorScheme.secondaryContainer
        : colorScheme.primaryContainer;
    final Color badgeFg = isDanger
        ? colorScheme.onErrorContainer
        : isWarn
        ? colorScheme.onSecondaryContainer
        : colorScheme.onPrimaryContainer;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: badgeBg,
                  child: Text(
                    '${entry.lakeLouiseScore}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: badgeFg,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.checkpointName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        '${controller.formatAltitude(entry.altitudeMeters)} • SpO2 ${entry.spo2Percent}% • HR ${entry.heartRateBpm} bpm',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    severity.label,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: badgeFg,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: colorScheme.outline,
                  ),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete Check-In',
                  onPressed: () => controller.deleteCheckIn(entry.id),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _buildScorePill('Headache ${entry.headacheScore}', colorScheme),
                _buildScorePill('GI ${entry.giScore}', colorScheme),
                _buildScorePill('Fatigue ${entry.fatigueScore}', colorScheme),
                _buildScorePill('Dizzy ${entry.dizzinessScore}', colorScheme),
                _buildScorePill(
                  'Water ${entry.hydrationLiters.toStringAsFixed(1)}L',
                  colorScheme,
                ),
              ],
            ),
            if (entry.redFlags.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: entry.redFlags.map((f) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      f.shortTag,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            if (entry.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                entry.notes,
                style: TextStyle(
                  fontSize: 11,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScorePill(String text, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
      ),
    );
  }
}
