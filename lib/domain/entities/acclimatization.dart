import 'dart:convert';
import 'dart:math';

enum AmsSeverity { none, mild, moderate, severe, emergency }

enum AltitudeSafetyZone { seaLevel, moderate, high, veryHigh, extreme }

enum EmergencySymptomFlag {
  ataxia,
  confusion,
  restingDyspnea,
  pinkSputum,
  cyanosis,
}

extension EmergencySymptomFlagInfo on EmergencySymptomFlag {
  String get label {
    switch (this) {
      case EmergencySymptomFlag.ataxia:
        return 'Loss of Balance (Ataxia)';
      case EmergencySymptomFlag.confusion:
        return 'Confusion / Altered Speech';
      case EmergencySymptomFlag.restingDyspnea:
        return 'Breathlessness at Rest';
      case EmergencySymptomFlag.pinkSputum:
        return 'Pink Frothy Cough (HAPE)';
      case EmergencySymptomFlag.cyanosis:
        return 'Blue Lips / Nails (Cyanosis)';
    }
  }

  String get shortTag {
    switch (this) {
      case EmergencySymptomFlag.ataxia:
        return 'HACE: Ataxia';
      case EmergencySymptomFlag.confusion:
        return 'HACE: Confusion';
      case EmergencySymptomFlag.restingDyspnea:
        return 'HAPE: Rest Dyspnea';
      case EmergencySymptomFlag.pinkSputum:
        return 'HAPE: Pink Sputum';
      case EmergencySymptomFlag.cyanosis:
        return 'Cyanosis';
    }
  }

  static EmergencySymptomFlag? fromName(String raw) {
    for (final flag in EmergencySymptomFlag.values) {
      if (flag.name == raw) return flag;
    }
    return null;
  }
}

extension AmsSeverityInfo on AmsSeverity {
  String get label {
    switch (this) {
      case AmsSeverity.none:
        return 'No AMS';
      case AmsSeverity.mild:
        return 'Mild AMS';
      case AmsSeverity.moderate:
        return 'Moderate AMS';
      case AmsSeverity.severe:
        return 'Severe AMS';
      case AmsSeverity.emergency:
        return 'HACE / HAPE Alert';
    }
  }
}

extension AltitudeSafetyZoneInfo on AltitudeSafetyZone {
  String get label {
    switch (this) {
      case AltitudeSafetyZone.seaLevel:
        return 'Low / Sea Level (<1,500m)';
      case AltitudeSafetyZone.moderate:
        return 'Moderate Altitude (1,500-2,499m)';
      case AltitudeSafetyZone.high:
        return 'High Altitude (2,500-3,499m)';
      case AltitudeSafetyZone.veryHigh:
        return 'Very High Altitude (3,500-5,499m)';
      case AltitudeSafetyZone.extreme:
        return 'Extreme Altitude (5,500m+)';
    }
  }
}

class AcclimatizationCheckIn {
  final String id;
  final String tripId;
  final String checkpointName;
  final double altitudeMeters;
  final int spo2Percent;
  final int heartRateBpm;
  // 2018 Lake Louise AMS Score Domains (each 0-3; total 0-12)
  final int headacheScore;
  final int giScore;
  final int fatigueScore;
  final int dizzinessScore;
  final List<EmergencySymptomFlag> redFlags;
  final double hydrationLiters;
  final String notes;
  final int recordedAt;

  const AcclimatizationCheckIn({
    required this.id,
    required this.tripId,
    required this.checkpointName,
    required this.altitudeMeters,
    required this.spo2Percent,
    required this.heartRateBpm,
    required this.headacheScore,
    required this.giScore,
    required this.fatigueScore,
    required this.dizzinessScore,
    required this.redFlags,
    required this.hydrationLiters,
    required this.notes,
    required this.recordedAt,
  });

  /// Official 2018 Lake Louise AMS Score (sum of 4 symptom domains, max 12).
  int get lakeLouiseScore =>
      headacheScore + giScore + fatigueScore + dizzinessScore;

  double get altitudeFeet => altitudeMeters * 3.28084;

  /// Under LLS 2018 criteria, headache >= 1 is mandatory for AMS diagnosis.
  /// Any HACE/HAPE red flag or SpO2 < 70% immediately triggers emergency severity.
  AmsSeverity get amsSeverity {
    if (redFlags.isNotEmpty || spo2Percent < 70) {
      return AmsSeverity.emergency;
    }
    if (headacheScore == 0) {
      return AmsSeverity.none;
    }
    final score = lakeLouiseScore;
    if (score >= 10) return AmsSeverity.severe;
    if (score >= 6) return AmsSeverity.moderate;
    if (score >= 3) return AmsSeverity.mild;
    return AmsSeverity.none;
  }

  AcclimatizationCheckIn copyWith({
    String? id,
    String? tripId,
    String? checkpointName,
    double? altitudeMeters,
    int? spo2Percent,
    int? heartRateBpm,
    int? headacheScore,
    int? giScore,
    int? fatigueScore,
    int? dizzinessScore,
    List<EmergencySymptomFlag>? redFlags,
    double? hydrationLiters,
    String? notes,
    int? recordedAt,
  }) {
    return AcclimatizationCheckIn(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      checkpointName: checkpointName ?? this.checkpointName,
      altitudeMeters: altitudeMeters ?? this.altitudeMeters,
      spo2Percent: spo2Percent ?? this.spo2Percent,
      heartRateBpm: heartRateBpm ?? this.heartRateBpm,
      headacheScore: headacheScore ?? this.headacheScore,
      giScore: giScore ?? this.giScore,
      fatigueScore: fatigueScore ?? this.fatigueScore,
      dizzinessScore: dizzinessScore ?? this.dizzinessScore,
      redFlags: redFlags ?? this.redFlags,
      hydrationLiters: hydrationLiters ?? this.hydrationLiters,
      notes: notes ?? this.notes,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trip_id': tripId,
      'checkpoint_name': checkpointName,
      'altitude_meters': altitudeMeters,
      'spo2_percent': spo2Percent,
      'heart_rate_bpm': heartRateBpm,
      'headache_score': headacheScore,
      'gi_score': giScore,
      'fatigue_score': fatigueScore,
      'dizziness_score': dizzinessScore,
      'red_flags_json': jsonEncode(redFlags.map((f) => f.name).toList()),
      'hydration_liters': hydrationLiters,
      'notes': notes,
      'recorded_at': recordedAt,
    };
  }

  factory AcclimatizationCheckIn.fromMap(Map<String, dynamic> map) {
    final List<EmergencySymptomFlag> parsedFlags = [];
    final rawFlags = map['red_flags_json'];
    if (rawFlags is String && rawFlags.isNotEmpty) {
      final decoded = jsonDecode(rawFlags);
      if (decoded is List) {
        for (final item in decoded) {
          if (item is String) {
            final match = EmergencySymptomFlagInfo.fromName(item);
            if (match != null) parsedFlags.add(match);
          }
        }
      }
    }

    return AcclimatizationCheckIn(
      id: map['id'] as String,
      tripId: map['trip_id'] as String,
      checkpointName: map['checkpoint_name'] as String,
      altitudeMeters: (map['altitude_meters'] as num).toDouble(),
      spo2Percent: (map['spo2_percent'] as num).toInt(),
      heartRateBpm: (map['heart_rate_bpm'] as num).toInt(),
      headacheScore: (map['headache_score'] as num? ?? 0).toInt(),
      giScore: (map['gi_score'] as num? ?? 0).toInt(),
      fatigueScore: (map['fatigue_score'] as num? ?? 0).toInt(),
      dizzinessScore: (map['dizziness_score'] as num? ?? 0).toInt(),
      redFlags: parsedFlags,
      hydrationLiters: (map['hydration_liters'] as num? ?? 3.0).toDouble(),
      notes: map['notes'] as String? ?? '',
      recordedAt: (map['recorded_at'] as num? ?? 0).toInt(),
    );
  }
}

class AcclimatizationRiskAnalysis {
  final double referenceAltitudeMeters;
  final AltitudeSafetyZone safetyZone;
  final double effectiveOxygenPercent;
  final double estimatedPressureHpa;
  final double sleepAscentDeltaMeters;
  final bool isAscentRateUnsafe;
  final int recommendedRestDays;
  final AmsSeverity currentSeverity;
  final int latestLakeLouiseScore;
  final int latestSpo2Percent;
  final int latestHeartRateBpm;
  final bool isSpo2LowForAltitude;
  final double recommendedHydrationLiters;
  final double maxSafeNextCampMeters;
  final List<EmergencySymptomFlag> activeRedFlags;
  final String tacticalActionPlan;
  final String descentGuidance;

  const AcclimatizationRiskAnalysis({
    required this.referenceAltitudeMeters,
    required this.safetyZone,
    required this.effectiveOxygenPercent,
    required this.estimatedPressureHpa,
    required this.sleepAscentDeltaMeters,
    required this.isAscentRateUnsafe,
    required this.recommendedRestDays,
    required this.currentSeverity,
    required this.latestLakeLouiseScore,
    required this.latestSpo2Percent,
    required this.latestHeartRateBpm,
    required this.isSpo2LowForAltitude,
    required this.recommendedHydrationLiters,
    required this.maxSafeNextCampMeters,
    required this.activeRedFlags,
    required this.tacticalActionPlan,
    required this.descentGuidance,
  });

  bool get hasRedFlags => activeRedFlags.isNotEmpty;
}

/// Pure physiological and ISA barometric engine for high-altitude AMS tracking.
class AcclimatizationEngine {
  static const double seaLevelPressureHpa = 1013.25;
  static const double maxSafeDailyAscentMeters = 500.0;

  /// Calculates ISA standard barometric pressure in hPa for [altitudeMeters].
  static double estimatePressureHpa(double altitudeMeters) {
    final clamped = altitudeMeters.clamp(0.0, 9000.0);
    final ratio = pow(1.0 - 2.25577e-5 * clamped, 5.25588).toDouble();
    return _roundOneDecimal(seaLevelPressureHpa * ratio);
  }

  /// Calculates effective oxygen availability relative to sea level (100%).
  static double estimateEffectiveOxygenPercent(double altitudeMeters) {
    final clamped = altitudeMeters.clamp(0.0, 9000.0);
    final ratio = pow(1.0 - 2.25577e-5 * clamped, 5.25588).toDouble();
    return _roundOneDecimal((ratio * 100.0).clamp(20.0, 100.0));
  }

  static AltitudeSafetyZone classifyAltitudeZone(double altitudeMeters) {
    if (altitudeMeters >= 5500) return AltitudeSafetyZone.extreme;
    if (altitudeMeters >= 3500) return AltitudeSafetyZone.veryHigh;
    if (altitudeMeters >= 2500) return AltitudeSafetyZone.high;
    if (altitudeMeters >= 1500) return AltitudeSafetyZone.moderate;
    return AltitudeSafetyZone.seaLevel;
  }

  static double recommendedDailyHydration(double altitudeMeters) {
    if (altitudeMeters >= 4500) return 4.5;
    if (altitudeMeters >= 3500) return 4.0;
    if (altitudeMeters >= 2500) return 3.5;
    return 3.0;
  }

  /// Typical resting SpO2 warning floor based on altitude band.
  static int spo2WarningFloor(double altitudeMeters) {
    if (altitudeMeters >= 5000) return 75;
    if (altitudeMeters >= 4000) return 80;
    if (altitudeMeters >= 3000) return 85;
    if (altitudeMeters >= 2000) return 90;
    return 94;
  }

  static AcclimatizationRiskAnalysis analyze({
    required List<AcclimatizationCheckIn> checkIns,
    required double liveAltitudeMeters,
  }) {
    final sorted = [...checkIns]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    final AcclimatizationCheckIn? latest = sorted.isNotEmpty
        ? sorted.last
        : null;
    final AcclimatizationCheckIn? previous = sorted.length >= 2
        ? sorted[sorted.length - 2]
        : null;

    final refAltitude = latest?.altitudeMeters ?? liveAltitudeMeters;
    final zone = classifyAltitudeZone(refAltitude);
    final oxygenPct = estimateEffectiveOxygenPercent(refAltitude);
    final pressureHpa = estimatePressureHpa(refAltitude);
    final hydrationTarget = recommendedDailyHydration(refAltitude);

    final ascentDelta = (latest != null && previous != null)
        ? _roundOneDecimal(latest.altitudeMeters - previous.altitudeMeters)
        : 0.0;

    final severity = latest?.amsSeverity ?? AmsSeverity.none;
    final lls = latest?.lakeLouiseScore ?? 0;
    final spo2 = latest?.spo2Percent ?? 97;
    final hr = latest?.heartRateBpm ?? 68;
    final redFlags = latest?.redFlags ?? const <EmergencySymptomFlag>[];

    final isSpo2Low = spo2 < spo2WarningFloor(refAltitude);

    // WMS/UIAA guideline: above 3000m, sleeping altitude gain should not exceed 500m/day
    final isAscentUnsafe =
        refAltitude >= 3000 && ascentDelta > maxSafeDailyAscentMeters;

    int restDays = 0;
    if (severity == AmsSeverity.moderate ||
        severity == AmsSeverity.severe ||
        severity == AmsSeverity.emergency) {
      restDays = 2;
    } else if (isAscentUnsafe || (refAltitude >= 3000 && ascentDelta >= 400)) {
      restDays = 1;
    } else if (severity == AmsSeverity.mild) {
      restDays = 1;
    }

    final double maxSafeNextCamp = (severity == AmsSeverity.none && !isSpo2Low)
        ? _roundOneDecimal(refAltitude + (refAltitude >= 3000 ? 500.0 : 800.0))
        : refAltitude;

    final String actionPlan;
    final String descentGuidance;

    switch (severity) {
      case AmsSeverity.emergency:
        actionPlan = 'IMMEDIATE EMERGENCY: Suspected HACE/HAPE or critical hypoxemia. Descend immediately (500-1000m minimum), administer supplemental oxygen if available, and activate expedition SOS beacon.';
        descentGuidance =
            'Target emergency descent below ${(max(0.0, refAltitude - 1000)).toStringAsFixed(0)} m immediately.';
        break;
      case AmsSeverity.severe:
        actionPlan =
            'STOP ASCENT & DESCEND NOW: Severe Acute Mountain Sickness (LLS $lls/12). Do not sleep higher. Initiate immediate descent of at least 500-800m with medical supervision.';
        descentGuidance =
            'Descend promptly toward ${(max(0.0, refAltitude - 700)).toStringAsFixed(0)} m.';
        break;
      case AmsSeverity.moderate:
        actionPlan =
            'HOLD & PREPARE DESCENT: Moderate AMS (LLS $lls/12). Halt ascent immediately, rest, hydrate (${hydrationTarget.toStringAsFixed(1)}L/day), and monitor every 2 hours. Descend 300-500m if symptoms fail to improve.';
        descentGuidance =
            'Fallback camp elevation: ${(max(0.0, refAltitude - 500)).toStringAsFixed(0)} m.';
        break;
      case AmsSeverity.mild:
        actionPlan =
            'HOLD ALTITUDE: Mild AMS (LLS $lls/12). Pause ascent for at least 24 hours, maintain hydration (${hydrationTarget.toStringAsFixed(1)}L/day), avoid alcohol/sedatives, and reassess prior to climbing higher.';
        descentGuidance =
            'Remain at ${refAltitude.toStringAsFixed(0)} m; descend if headache worsens.';
        break;
      case AmsSeverity.none:
        if (isAscentUnsafe) {
          actionPlan =
              'RAPID ASCENT WARNING: Last sleeping elevation jump (+${ascentDelta.toStringAsFixed(0)}m) exceeded the safe 500m/day UIAA ceiling above 3,000m. Insert a mandatory acclimatization rest day before further ascent.';
          descentGuidance =
              'Stabilize at ${refAltitude.toStringAsFixed(0)} m for 24h before next camp.';
        } else if (isSpo2Low) {
          actionPlan =
              'LOW SpO2 ADVISORY: Resting saturation ($spo2%) is below the expected floor (${spo2WarningFloor(refAltitude)}%) for ${refAltitude.toStringAsFixed(0)}m. Repeat pulse oximetry after warm-up, rest, and deep paced breathing.';
          descentGuidance =
              'Avoid sleeping above ${refAltitude.toStringAsFixed(0)} m until SpO2 recovers.';
        } else {
          actionPlan = 'NOMINAL ACCLIMATIZATION: Vitals and Lake Louise score are within safe parameters. Follow climb-high, sleep-low staging and cap next sleeping elevation gain at 500m above 3,000m.';
          descentGuidance =
              'No descent required. Safe next camp ceiling: ${maxSafeNextCamp.toStringAsFixed(0)} m.';
        }
        break;
    }

    return AcclimatizationRiskAnalysis(
      referenceAltitudeMeters: _roundOneDecimal(refAltitude),
      safetyZone: zone,
      effectiveOxygenPercent: oxygenPct,
      estimatedPressureHpa: pressureHpa,
      sleepAscentDeltaMeters: ascentDelta,
      isAscentRateUnsafe: isAscentUnsafe,
      recommendedRestDays: restDays,
      currentSeverity: severity,
      latestLakeLouiseScore: lls,
      latestSpo2Percent: spo2,
      latestHeartRateBpm: hr,
      isSpo2LowForAltitude: isSpo2Low,
      recommendedHydrationLiters: hydrationTarget,
      maxSafeNextCampMeters: maxSafeNextCamp,
      activeRedFlags: redFlags,
      tacticalActionPlan: actionPlan,
      descentGuidance: descentGuidance,
    );
  }

  static double _roundOneDecimal(double value) {
    return (value * 10).roundToDouble() / 10.0;
  }
}
