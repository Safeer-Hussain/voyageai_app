import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voyage_ai_app/core/theme/app_theme.dart';
import 'package:voyage_ai_app/core/theme/theme_controller.dart';
import 'package:voyage_ai_app/di/app_bindings.dart';
import 'package:voyage_ai_app/di/service_locator.dart';
import 'package:voyage_ai_app/domain/repositories/acclimatization_repository.dart';
import 'package:voyage_ai_app/domain/repositories/concierge_repository.dart';
import 'package:voyage_ai_app/domain/repositories/currency_repository.dart';
import 'package:voyage_ai_app/domain/repositories/document_repository.dart';
import 'package:voyage_ai_app/domain/repositories/expense_repository.dart';
import 'package:voyage_ai_app/domain/repositories/flight_claim_repository.dart';
import 'package:voyage_ai_app/domain/repositories/group_settlement_repository.dart';
import 'package:voyage_ai_app/domain/repositories/itinerary_repository.dart';
import 'package:voyage_ai_app/domain/repositories/jetlag_repository.dart';
import 'package:voyage_ai_app/domain/repositories/packing_repository.dart';
import 'package:voyage_ai_app/domain/repositories/telemetry_repository.dart';
import 'package:voyage_ai_app/presentation/group_settlement/controllers/group_settlement_controller.dart';
import 'package:voyage_ai_app/presentation/group_settlement/views/group_settlement_view.dart';
import 'package:voyage_ai_app/presentation/group_settlement/views/widgets/minimized_transfers_card.dart';
import 'package:voyage_ai_app/presentation/group_settlement/views/widgets/settlement_cockpit_card.dart';

import '../unit/acclimatization_controller_test.dart';
import '../unit/ai_concierge_controller_test.dart';
import '../unit/currency_cheat_sheet_controller_test.dart';
import '../unit/document_vault_controller_test.dart';
import '../unit/expense_ledger_controller_test.dart';
import '../unit/flight_claim_controller_test.dart';
import '../unit/group_settlement_controller_test.dart';
import '../unit/itinerary_controller_test.dart';
import '../unit/jetlag_controller_test.dart';
import '../unit/packing_checklist_controller_test.dart';
import 'shell_hero_tags_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    if (sl.isRegistered<SharedPreferences>()) {
      sl.unregister<SharedPreferences>();
    }
    sl.registerSingleton<SharedPreferences>(prefs);

    if (sl.isRegistered<ThemeController>()) {
      sl.unregister<ThemeController>();
    }
    sl.registerSingleton<ThemeController>(ThemeController(prefs));

    if (sl.isRegistered<ItineraryRepository>()) {
      sl.unregister<ItineraryRepository>();
    }
    sl.registerSingleton<ItineraryRepository>(MockItineraryRepository());

    if (sl.isRegistered<DocumentRepository>()) {
      sl.unregister<DocumentRepository>();
    }
    sl.registerSingleton<DocumentRepository>(MockDocumentRepository());

    if (sl.isRegistered<ExpenseRepository>()) {
      sl.unregister<ExpenseRepository>();
    }
    sl.registerSingleton<ExpenseRepository>(MockExpenseRepository());

    if (sl.isRegistered<ConciergeRepository>()) {
      sl.unregister<ConciergeRepository>();
    }
    sl.registerSingleton<ConciergeRepository>(MockConciergeRepository());

    if (sl.isRegistered<TelemetryRepository>()) {
      sl.unregister<TelemetryRepository>();
    }
    sl.registerSingleton<TelemetryRepository>(MockTelemetryRepository());

    if (sl.isRegistered<PackingRepository>()) {
      sl.unregister<PackingRepository>();
    }
    sl.registerSingleton<PackingRepository>(MockPackingRepository());

    if (sl.isRegistered<JetlagRepository>()) {
      sl.unregister<JetlagRepository>();
    }
    sl.registerSingleton<JetlagRepository>(MockJetlagRepository());

    if (sl.isRegistered<CurrencyRepository>()) {
      sl.unregister<CurrencyRepository>();
    }
    sl.registerSingleton<CurrencyRepository>(MockCurrencyRepository());

    if (sl.isRegistered<FlightClaimRepository>()) {
      sl.unregister<FlightClaimRepository>();
    }
    sl.registerSingleton<FlightClaimRepository>(MockFlightClaimRepository());

    if (sl.isRegistered<GroupSettlementRepository>()) {
      sl.unregister<GroupSettlementRepository>();
    }
    sl.registerSingleton<GroupSettlementRepository>(
      MockGroupSettlementRepository(),
    );

    if (sl.isRegistered<AcclimatizationRepository>()) {
      sl.unregister<AcclimatizationRepository>();
    }
    sl.registerSingleton<AcclimatizationRepository>(
      MockAcclimatizationRepository(),
    );
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'GroupSettlementView renders unique FAB heroTag, matrix, settlements and settles on tap',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.darkTheme,
          initialBinding: AppBindings(),
          home: const GroupSettlementView(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify unique FAB heroTag
      final fabFinder = find.byType(FloatingActionButton);
      expect(fabFinder, findsOneWidget);
      final fab = tester.widget<FloatingActionButton>(fabFinder);
      expect(fab.heroTag, 'fab_group_settlement_add');

      // Verify key structural cards and headers
      expect(find.byType(SettlementCockpitCard), findsOneWidget);
      expect(find.byType(MinimizedTransfersCard), findsOneWidget);
      expect(find.text('GROUP SETTLEMENT COCKPIT'), findsOneWidget);
      expect(find.text('MINIMAL CASH-FLOW SETTLEMENTS'), findsOneWidget);
      expect(
        find.text('PAIRWISE DEBT MATRIX (ROW OWES COLUMN)'),
        findsOneWidget,
      );
      expect(find.text('Safeer Hussain'), findsWidgets);

      // Tap Settle on first recommended transfer and confirm immediate UI + model update
      final ctrl = Get.find<GroupSettlementController>();
      expect(ctrl.settlementPayments, isEmpty);
      await tester.tap(find.text('Settle').first);
      await tester.pumpAndSettle();

      expect(ctrl.settlementPayments.length, 1);
      expect(find.text('RECORDED SETTLEMENTS (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Zero RenderFlex overflow on 800x360 landscape viewport and Add Squad Member form validates',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          initialBinding: AppBindings(),
          home: const GroupSettlementView(),
        ),
      );
      await tester.pumpAndSettle();

      // Two-pane layout active in landscape
      expect(find.byType(SettlementCockpitCard), findsOneWidget);
      expect(find.byType(MinimizedTransfersCard), findsOneWidget);
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Open Add Squad Member modal sheet and validate empty submission
      await tester.tap(find.byTooltip('Add Squad Member'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add to Split Roster'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter at least 2 characters for member name'),
        findsOneWidget,
      );

      // Enter valid traveler and submit
      await tester.enterText(find.byType(TextFormField).first, 'Zara Siddiqui');
      await tester.tap(find.text('Add to Split Roster'));
      await tester.pumpAndSettle();

      expect(find.text('Zara Siddiqui'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Split Expense bottom sheet validates empty submission, logs equal expense, and opens summary dossier',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.darkTheme,
          initialBinding: AppBindings(),
          home: const GroupSettlementView(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Split Expense bottom sheet via FAB
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Submit empty form to trigger inline error validation
      await tester.tap(find.text('Save & Recalculate Matrix'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter expense title'), findsOneWidget);
      expect(find.text('Enter amount'), findsOneWidget);

      // Fill valid title and amount
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Satellite Phone Airtime');
      await tester.enterText(fields.at(1), '120');
      await tester.tap(find.text('Save & Recalculate Matrix'));
      await tester.pumpAndSettle();

      final ctrl = Get.find<GroupSettlementController>();
      expect(ctrl.sharedExpenses.length, 5);
      expect(find.text('Satellite Phone Airtime'), findsOneWidget);

      // Open Export Settlement Dossier sheet
      await tester.tap(find.byTooltip('Export Settlement Dossier'));
      await tester.pumpAndSettle();
      expect(find.text('Group Settlement Dossier'), findsOneWidget);
      expect(find.text('Copy Settlement Summary'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Zero RenderFlex overflow on narrow 360x780 portrait handset including Split Expense sheet',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.darkTheme,
          initialBinding: AppBindings(),
          home: const GroupSettlementView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Open Split Expense bottom sheet on 360dp width
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Switch to Exact Custom Split on 360dp width
      await tester.tap(find.text('Exact Custom Split'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter exact share per traveler in USD:'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
