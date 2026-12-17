import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_feedback.dart';
import '../../itinerary/controllers/itinerary_controller.dart';
import '../controllers/group_settlement_controller.dart';
import 'widgets/add_group_expense_sheet.dart';
import 'widgets/add_traveler_sheet.dart';
import 'widgets/group_expenses_and_history_section.dart';
import 'widgets/minimized_transfers_card.dart';
import 'widgets/settlement_cockpit_card.dart';
import 'widgets/settlement_summary_sheet.dart';

class GroupSettlementView extends StatefulWidget {
  const GroupSettlementView({super.key});

  @override
  State<GroupSettlementView> createState() => _GroupSettlementViewState();
}

class _GroupSettlementViewState extends State<GroupSettlementView> {
  late final GroupSettlementController _controller;
  late final ItineraryController _itineraryCtrl;

  String get _currentTripId =>
      _itineraryCtrl.activeTrip.value?.id ?? 'trip_hunza_7d';

  @override
  void initState() {
    super.initState();
    _controller = Get.find<GroupSettlementController>();
    _itineraryCtrl = Get.find<ItineraryController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.activeTripId.value != _currentTripId) {
        _controller.loadTripData(_currentTripId);
      }
    });
  }

  void _showAddTravelerSheet(BuildContext context, String tripId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddTravelerSheet(tripId: tripId),
    );
  }

  void _showAddGroupExpenseSheet(BuildContext context, String tripId) {
    if (_controller.travelers.isEmpty) {
      AppFeedback.showWarning(
        title: 'Squad Required',
        message: 'Add at least one traveler before logging shared expenses.',
      );
      _showAddTravelerSheet(context, tripId);
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddGroupExpenseSheet(tripId: tripId),
    );
  }

  void _showSummarySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SettlementSummarySheet(controller: _controller),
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
          'GROUP SETTLEMENT & DEBT MATRIX',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: isLandscape ? 12 : 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1, size: 20),
            tooltip: 'Add Squad Member',
            onPressed: () => _showAddTravelerSheet(context, tripId),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined, size: 20),
            tooltip: 'Export Settlement Dossier',
            onPressed: () => _showSummarySheet(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_group_settlement_add',
        onPressed: () => _showAddGroupExpenseSheet(context, tripId),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        icon: const Icon(Icons.add_card, size: 20),
        label: const Text(
          'Split Expense',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          if (_controller.isLoading.value &&
              _controller.settlementPlan.value == null) {
            return Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            );
          }

          final cockpit = SettlementCockpitCard(
            controller: _controller,
            tripId: tripId,
            onAddTraveler: () => _showAddTravelerSheet(context, tripId),
          );

          final transfersAndMatrix = MinimizedTransfersCard(
            controller: _controller,
            tripId: tripId,
          );

          final expensesAndHistory = GroupExpensesAndHistorySection(
            controller: _controller,
          );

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
                        transfersAndMatrix,
                        const SizedBox(height: 12),
                        expensesAndHistory,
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
                transfersAndMatrix,
                const SizedBox(height: 12),
                expensesAndHistory,
                const SizedBox(height: 80),
              ],
            ),
          );
        }),
      ),
    );
  }
}
