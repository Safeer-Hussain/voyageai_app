import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../domain/entities/acclimatization.dart';
import '../../../domain/repositories/acclimatization_repository.dart';

class AcclimatizationController extends GetxController {
  final AcclimatizationRepository _repository;

  AcclimatizationController(this._repository);

  final RxString activeTripId = ''.obs;
  final RxList<AcclimatizationCheckIn> checkIns =
      <AcclimatizationCheckIn>[].obs;
  final Rxn<AcclimatizationRiskAnalysis> analysis =
      Rxn<AcclimatizationRiskAnalysis>();
  final RxDouble liveAltitudeMeters = 2438.4.obs;
  final RxBool useMetricUnits = true.obs;
  final Rxn<AmsSeverity> selectedSeverityFilter = Rxn<AmsSeverity>();
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    recomputeAnalysis();
  }

  Future<void> loadTripData(String tripId) async {
    activeTripId.value = tripId;
    selectedSeverityFilter.value = null;
    isLoading.value = true;
    try {
      final loaded = await _repository.getCheckInsForTrip(tripId);
      loaded.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      checkIns.assignAll(loaded);
      recomputeAnalysis();
    } finally {
      isLoading.value = false;
    }
  }

  void recomputeAnalysis() {
    analysis.value = AcclimatizationEngine.analyze(
      checkIns: checkIns.toList(),
      liveAltitudeMeters: liveAltitudeMeters.value,
    );
  }

  void syncAltitudeFromTelemetry(
    double altitudeMeters, {
    bool notifyUser = true,
  }) {
    liveAltitudeMeters.value = (altitudeMeters * 10).roundToDouble() / 10.0;
    recomputeAnalysis();
    if (notifyUser) {
      AppFeedback.showInfo(
        title: 'Altimeter Synchronized',
        message:
            'Live altitude datum updated to ${formatAltitude(altitudeMeters)}.',
      );
    }
  }

  void toggleUnitSystem() {
    useMetricUnits.value = !useMetricUnits.value;
  }

  void setSeverityFilter(AmsSeverity? severity) {
    if (selectedSeverityFilter.value == severity) {
      selectedSeverityFilter.value = null;
    } else {
      selectedSeverityFilter.value = severity;
    }
  }

  String formatAltitude(double meters) {
    if (useMetricUnits.value) {
      return '${meters.toStringAsFixed(0)} m';
    }
    final feet = meters * 3.28084;
    return '${feet.toStringAsFixed(0)} ft';
  }

  String formatAltitudeDelta(double deltaMeters) {
    final sign = deltaMeters > 0 ? '+' : '';
    if (useMetricUnits.value) {
      return '$sign${deltaMeters.toStringAsFixed(0)} m';
    }
    final feet = deltaMeters * 3.28084;
    return '$sign${feet.toStringAsFixed(0)} ft';
  }

  List<AcclimatizationCheckIn> get filteredCheckIns {
    final filter = selectedSeverityFilter.value;
    if (filter == null) return checkIns;
    return checkIns.where((c) => c.amsSeverity == filter).toList();
  }

  /// Chronological ascending list suitable for altitude and SpO2 trajectory charts.
  List<AcclimatizationCheckIn> get chronologicalCheckIns {
    return [...checkIns]..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  }

  Future<bool> logCheckIn({
    required String tripId,
    required String checkpointName,
    required double altitudeMeters,
    required int spo2Percent,
    required int heartRateBpm,
    required int headacheScore,
    required int giScore,
    required int fatigueScore,
    required int dizzinessScore,
    required List<EmergencySymptomFlag> redFlags,
    required double hydrationLiters,
    required String notes,
  }) async {
    final cleanName = checkpointName.trim();
    if (cleanName.isEmpty) {
      AppFeedback.showWarning(
        title: 'Validation Error',
        message: 'Enter a checkpoint or camp name.',
      );
      return false;
    }
    if (altitudeMeters < 0 || altitudeMeters > 9000) {
      AppFeedback.showWarning(
        title: 'Invalid Altitude',
        message: 'Altitude must be between 0 m and 9,000 m.',
      );
      return false;
    }
    if (spo2Percent < 40 || spo2Percent > 100) {
      AppFeedback.showWarning(
        title: 'Invalid SpO2',
        message: 'Pulse oximetry saturation must be between 40% and 100%.',
      );
      return false;
    }
    if (heartRateBpm < 30 || heartRateBpm > 220) {
      AppFeedback.showWarning(
        title: 'Invalid Heart Rate',
        message: 'Resting heart rate must be between 30 and 220 bpm.',
      );
      return false;
    }
    if (hydrationLiters < 0 || hydrationLiters > 12) {
      AppFeedback.showWarning(
        title: 'Invalid Hydration',
        message: 'Hydration intake must be between 0 and 12 liters.',
      );
      return false;
    }

    final checkIn = AcclimatizationCheckIn(
      id: 'ams_${DateTime.now().microsecondsSinceEpoch}',
      tripId: tripId,
      checkpointName: cleanName,
      altitudeMeters: altitudeMeters,
      spo2Percent: spo2Percent,
      heartRateBpm: heartRateBpm,
      headacheScore: headacheScore.clamp(0, 3),
      giScore: giScore.clamp(0, 3),
      fatigueScore: fatigueScore.clamp(0, 3),
      dizzinessScore: dizzinessScore.clamp(0, 3),
      redFlags: List<EmergencySymptomFlag>.from(redFlags),
      hydrationLiters: hydrationLiters,
      notes: notes.trim(),
      recordedAt: DateTime.now().millisecondsSinceEpoch,
    );

    checkIns.insert(0, checkIn);
    checkIns.refresh();
    await _repository.addCheckIn(checkIn);
    recomputeAnalysis();

    final severity = checkIn.amsSeverity;
    if (severity == AmsSeverity.emergency || severity == AmsSeverity.severe) {
      AppFeedback.showError(
        title: '${severity.label} Detected',
        message:
            'LLS ${checkIn.lakeLouiseScore}/12 at $cleanName. Follow immediate descent protocol.',
      );
    } else if (severity == AmsSeverity.moderate ||
        severity == AmsSeverity.mild) {
      AppFeedback.showWarning(
        title: 'Check-In Logged (${severity.label})',
        message:
            'LLS ${checkIn.lakeLouiseScore}/12, SpO2 $spo2Percent%. Hold ascent and reassess.',
      );
    } else {
      AppFeedback.showSuccess(
        title: 'Check-In Logged',
        message:
            '$cleanName at ${formatAltitude(altitudeMeters)} recorded (SpO2 $spo2Percent%).',
      );
    }
    return true;
  }

  Future<void> deleteCheckIn(String checkInId) async {
    checkIns.removeWhere((c) => c.id == checkInId);
    checkIns.refresh();
    await _repository.deleteCheckIn(checkInId);
    recomputeAnalysis();

    AppFeedback.showInfo(
      title: 'Check-In Removed',
      message: 'Altitude telemetry entry deleted from log.',
    );
  }

  String generateClinicalDossierText() {
    final risk = analysis.value;
    if (risk == null) {
      return 'VoyageAI High-Altitude AMS Telemetry Dossier: No telemetry loaded.';
    }

    final buffer = StringBuffer();
    buffer.writeln('VOYAGEAI HIGH-ALTITUDE ACCLIMATIZATION & AMS DOSSIER');
    buffer.writeln('Protocol Standard: 2018 Lake Louise AMS Score + UIAA/WMS');
    buffer.writeln(
      'Reference Altitude: ${formatAltitude(risk.referenceAltitudeMeters)} (${risk.safetyZone.label})',
    );
    buffer.writeln(
      'Barometric Pressure: ${risk.estimatedPressureHpa.toStringAsFixed(1)} hPa | Effective O2: ${risk.effectiveOxygenPercent.toStringAsFixed(1)}%',
    );
    buffer.writeln(
      'Latest Status: ${risk.currentSeverity.label} (LLS ${risk.latestLakeLouiseScore}/12)',
    );
    buffer.writeln(
      'Latest Vitals: SpO2 ${risk.latestSpo2Percent}% | Heart Rate ${risk.latestHeartRateBpm} bpm',
    );
    buffer.writeln(
      'Hydration Target: ${risk.recommendedHydrationLiters.toStringAsFixed(1)} L / day',
    );
    buffer.writeln(
      'Ascent Delta: ${formatAltitudeDelta(risk.sleepAscentDeltaMeters)} | Unsafe (>500m/day >3000m): ${risk.isAscentRateUnsafe ? 'YES' : 'NO'}',
    );
    buffer.writeln('Rest Days Recommended: ${risk.recommendedRestDays}');
    if (risk.hasRedFlags) {
      buffer.writeln(
        'RED FLAGS: ${risk.activeRedFlags.map((f) => f.shortTag).join(', ')}',
      );
    }
    buffer.writeln('');
    buffer.writeln('TACTICAL MEDICAL PROTOCOL:');
    buffer.writeln(risk.tacticalActionPlan);
    buffer.writeln(risk.descentGuidance);
    buffer.writeln('');
    buffer.writeln('CHECKPOINT HISTORY (${checkIns.length} ENTRIES):');
    for (final c in checkIns) {
      final flagsText = c.redFlags.isEmpty
          ? 'None'
          : c.redFlags.map((f) => f.shortTag).join('; ');
      buffer.writeln(
        '- ${c.checkpointName} | ${formatAltitude(c.altitudeMeters)} | SpO2 ${c.spo2Percent}% | HR ${c.heartRateBpm} bpm | LLS ${c.lakeLouiseScore}/12 (${c.amsSeverity.label}) | Red Flags: $flagsText',
      );
    }
    return buffer.toString().trim();
  }

  void copyDossierToClipboard() {
    final text = generateClinicalDossierText();
    Clipboard.setData(ClipboardData(text: text));
    AppFeedback.showSuccess(
      title: 'Clinical Dossier Copied',
      message: 'Copied AMS telemetry report for radio or medic relay.',
    );
  }
}
