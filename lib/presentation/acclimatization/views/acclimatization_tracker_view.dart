import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../itinerary/controllers/itinerary_controller.dart';
import '../../telemetry_hud/controllers/telemetry_hud_controller.dart';
import '../controllers/acclimatization_controller.dart';
import 'widgets/acclimatization_charts_card.dart';
import 'widgets/acclimatization_cockpit_card.dart';
import 'widgets/acclimatization_dossier_sheet.dart';
import 'widgets/ams_history_section.dart';
import 'widgets/log_checkin_sheet.dart';

class AcclimatizationTrackerView extends StatefulWidget {
  const AcclimatizationTrackerView({super.key});

  @override
  State<AcclimatizationTrackerView> createState() =>
      _AcclimatizationTrackerViewState();
}

class _AcclimatizationTrackerViewState
    extends State<AcclimatizationTrackerView> {
  late final AcclimatizationController _controller;
  late final ItineraryController _itineraryCtrl;

  String get _currentTripId =>
      _itineraryCtrl.activeTrip.value?.id ?? 'trip_hunza_7d';

  @override
  void initState() {
    super.initState();
    _controller = Get.find<AcclimatizationController>();
    _itineraryCtrl = Get.find<ItineraryController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncTelemetryIfAvailable(notifyUser: false);
      if (_controller.activeTripId.value != _currentTripId) {
        _controller.loadTripData(_currentTripId);
      }
    });
  }

  void _syncTelemetryIfAvailable({bool notifyUser = true}) {
    if (Get.isRegistered<TelemetryHudController>()) {
      final hud = Get.find<TelemetryHudController>();
      final alt = hud.currentTelemetry.value?.altitudeMeters;
      if (alt != null) {
        _controller.syncAltitudeFromTelemetry(alt, notifyUser: notifyUser);
        return;
      }
    }
    _controller.syncAltitudeFromTelemetry(
      _controller.liveAltitudeMeters.value,
      notifyUser: notifyUser,
    );
  }

  void _showLogCheckInSheet(BuildContext context, String tripId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => LogCheckInSheet(tripId: tripId),
    );
  }

  void _showDossierSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AcclimatizationDossierSheet(controller: _controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final tripId = _currentTripId;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: isLandscape ? 36 : 48,
        title: Text(
          'ALTITUDE & AMS TELEMETRY',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: isLandscape ? 12 : 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        actions: [
          Obx(
            () => TextButton(
              onPressed: _controller.toggleUnitSystem,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                _controller.useMetricUnits.value ? 'm' : 'ft',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: colorScheme.primary,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.medical_information_outlined, size: 20),
            tooltip: 'Export AMS Dossier',
            onPressed: () => _showDossierSheet(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_acclimatization_log_checkin',
        onPressed: () => _showLogCheckInSheet(context, tripId),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        icon: const Icon(Icons.add_chart, size: 20),
        label: const Text(
          'Log Check-In',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          if (_controller.isLoading.value &&
              _controller.analysis.value == null) {
            return Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            );
          }

          final cockpit = AcclimatizationCockpitCard(
            controller: _controller,
            onSyncTelemetry: () => _syncTelemetryIfAvailable(notifyUser: true),
          );
          final charts = AcclimatizationChartsCard(controller: _controller);
          final history = AmsHistorySection(controller: _controller);

          if (isLandscape) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [cockpit, const SizedBox(height: 72)],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  flex: 6,
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        charts,
                        const SizedBox(height: 12),
                        history,
                        const SizedBox(height: 72),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cockpit,
                const SizedBox(height: 12),
                charts,
                const SizedBox(height: 12),
                history,
                const SizedBox(height: 80),
              ],
            ),
          );
        }),
      ),
    );
  }
}
