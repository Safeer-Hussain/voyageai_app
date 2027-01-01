import 'package:fl_chart/fl_chart.dart';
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
import 'package:voyage_ai_app/presentation/acclimatization/controllers/acclimatization_controller.dart';
import 'package:voyage_ai_app/presentation/acclimatization/views/acclimatization_tracker_view.dart';
import 'package:voyage_ai_app/presentation/acclimatization/views/widgets/acclimatization_charts_card.dart';
import 'package:voyage_ai_app/presentation/acclimatization/views/widgets/acclimatization_cockpit_card.dart';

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
    'AcclimatizationTrackerView renders unique FAB heroTag, cockpit, and dual charts',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.darkTheme,
          initialBinding: AppBindings(),
          home: const AcclimatizationTrackerView(),
        ),
      );
      await tester.pumpAndSettle();

      final fabFinder = find.byType(FloatingActionButton);
      expect(fabFinder, findsOneWidget);
      final fab = tester.widget<FloatingActionButton>(fabFinder);
      expect(fab.heroTag, 'fab_acclimatization_log_checkin');

      expect(find.byType(AcclimatizationCockpitCard), findsOneWidget);
      expect(find.byType(AcclimatizationChartsCard), findsOneWidget);
      expect(find.byType(LineChart), findsNWidgets(2));
      expect(find.text('ACCLIMATIZATION & AMS COCKPIT'), findsOneWidget);
      expect(find.text('Passu Glacier Camp'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Zero RenderFlex overflow on 800x360 landscape viewport and unit toggle switches m to ft',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          initialBinding: AppBindings(),
          home: const AcclimatizationTrackerView(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AcclimatizationCockpitCard), findsOneWidget);
      expect(find.byType(AcclimatizationChartsCard), findsOneWidget);
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(tester.takeException(), isNull);

      final ctrl = Get.find<AcclimatizationController>();
      expect(ctrl.useMetricUnits.value, isTrue);
      await tester.tap(find.text('m'));
      await tester.pumpAndSettle();
      expect(ctrl.useMetricUnits.value, isFalse);
      expect(find.text('ft'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LogCheckInSheet validates empty submission, saves check-in, and opens AMS dossier on 360dp width',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.darkTheme,
          initialBinding: AppBindings(),
          home: const AcclimatizationTrackerView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Open Log Check-In modal sheet
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Trigger inline validation error (scroll button into view on 360x780 sheet)
      final saveButton = find.text('Save Altitude Check-In');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      final checkpointField = find.byType(TextFormField).at(0);
      await tester.ensureVisible(checkpointField);
      await tester.pumpAndSettle();
      expect(find.text('Enter checkpoint name'), findsOneWidget);

      // Fill valid checkpoint and submit
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Hopar Glacier Lookout');
      await tester.enterText(fields.at(1), '3450');
      await tester.enterText(fields.at(2), '87');
      await tester.enterText(fields.at(3), '91');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      final ctrl = Get.find<AcclimatizationController>();
      expect(ctrl.checkIns.length, 4);
      final addedTile = find.text('Hopar Glacier Lookout');
      await tester.ensureVisible(addedTile);
      await tester.pumpAndSettle();
      expect(addedTile, findsOneWidget);

      // Open AMS Clinical Dossier sheet
      await tester.tap(find.byTooltip('Export AMS Dossier'));
      await tester.pumpAndSettle();
      expect(find.text('AMS Clinical Telemetry Dossier'), findsOneWidget);
      expect(find.text('Copy Clinical Report'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
