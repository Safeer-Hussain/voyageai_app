import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../domain/entities/acclimatization.dart';
import '../../controllers/acclimatization_controller.dart';

class AcclimatizationCockpitCard extends StatelessWidget {
  final AcclimatizationController controller;
  final VoidCallback onSyncTelemetry;

  const AcclimatizationCockpitCard({
    super.key,
    required this.controller,
    required this.onSyncTelemetry,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(() {
      final risk = controller.analysis.value;
      if (risk == null) {
        return const SizedBox.shrink();
      }

      final severity = risk.currentSeverity;
      final isEmergency =
          severity == AmsSeverity.emergency || severity == AmsSeverity.severe;
      final isCaution =
          severity == AmsSeverity.moderate ||
          severity == AmsSeverity.mild ||
          risk.isAscentRateUnsafe ||
          risk.isSpo2LowForAltitude;

      final Color bannerBg = isEmergency
          ? colorScheme.errorContainer
          : isCaution
          ? colorScheme.secondaryContainer
          : colorScheme.primaryContainer;
      final Color bannerFg = isEmergency
          ? colorScheme.onErrorContainer
          : isCaution
          ? colorScheme.onSecondaryContainer
          : colorScheme.onPrimaryContainer;
      final IconData bannerIcon = isEmergency
          ? Icons.emergency_outlined
          : isCaution
          ? Icons.warning_amber_rounded
          : Icons.verified_outlined;

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Row
              Row(
                children: [
                  Icon(Icons.terrain, size: 18, color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ACCLIMATIZATION & AMS COCKPIT',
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
                  ActionChip(
                    avatar: Icon(
                      Icons.sensors,
                      size: 14,
                      color: colorScheme.primary,
                    ),
                    label: Text(
                      'Sync Alt',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    onPressed: onSyncTelemetry,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Risk Banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: bannerBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(bannerIcon, size: 18, color: bannerFg),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            severity.label.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                              color: bannerFg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surface.withAlpha(180),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'LLS ${risk.latestLakeLouiseScore}/12',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      risk.safetyZone.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: bannerFg,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      risk.tacticalActionPlan,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.3,
                        color: bannerFg,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Row 1: Altitude, O2 Availability, Barometric Pressure
              Row(
                children: [
                  Expanded(
                    child: _buildVitalTile(
                      label: 'ELEVATION',
                      value: controller.formatAltitude(
                        risk.referenceAltitudeMeters,
                      ),
                      sub:
                          'Delta ${controller.formatAltitudeDelta(risk.sleepAscentDeltaMeters)}',
                      valueColor: risk.isAscentRateUnsafe
                          ? colorScheme.error
                          : colorScheme.onSurface,
                      colorScheme: colorScheme,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildVitalTile(
                      label: 'EFFECTIVE O2',
                      value:
                          '${risk.effectiveOxygenPercent.toStringAsFixed(1)}%',
                      sub:
                          '${risk.estimatedPressureHpa.toStringAsFixed(0)} hPa',
                      valueColor: colorScheme.primary,
                      colorScheme: colorScheme,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Row 2: SpO2, HR, Hydration
              Row(
                children: [
                  Expanded(
                    child: _buildVitalTile(
                      label: 'SpO2 SAT',
                      value: '${risk.latestSpo2Percent}%',
                      sub: risk.isSpo2LowForAltitude
                          ? 'Below floor'
                          : 'Nominal',
                      valueColor: risk.isSpo2LowForAltitude
                          ? colorScheme.error
                          : colorScheme.primary,
                      colorScheme: colorScheme,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildVitalTile(
                      label: 'HEART RATE',
                      value: '${risk.latestHeartRateBpm} bpm',
                      sub: 'Resting pulse',
                      valueColor: colorScheme.secondary,
                      colorScheme: colorScheme,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildVitalTile(
                      label: 'HYDRATION',
                      value:
                          '${risk.recommendedHydrationLiters.toStringAsFixed(1)} L',
                      sub: 'Daily target',
                      valueColor: colorScheme.tertiary,
                      colorScheme: colorScheme,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Safe Ceiling & Rest Prescription Strip
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.hotel_outlined,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        risk.descentGuidance,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${risk.recommendedRestDays}d rest',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (risk.hasRedFlags) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: risk.activeRedFlags.map((flag) {
                    return Chip(
                      avatar: Icon(
                        Icons.priority_high,
                        size: 14,
                        color: colorScheme.onErrorContainer,
                      ),
                      label: Text(
                        flag.shortTag,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                      backgroundColor: colorScheme.errorContainer,
                      visualDensity: VisualDensity.compact,
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _buildVitalTile({
    required String label,
    required String value,
    required String sub,
    required Color valueColor,
    required ColorScheme colorScheme,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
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
              fontWeight: FontWeight.w900,
              color: valueColor,
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9, color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
