import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:purse_manager/core/dates.dart';
import 'package:purse_manager/core/theme.dart';
import 'package:purse_manager/data/app_database.dart';
import 'package:purse_manager/data/bill_repository.dart';
import 'package:purse_manager/data/karigar.dart';
import 'package:purse_manager/data/karigar_repository.dart';
import 'package:purse_manager/data/lot.dart';
import 'package:purse_manager/data/lot_repository.dart';
import 'package:purse_manager/data/receipt_repository.dart';
import 'package:purse_manager/l10n/app_localizations.dart';
import 'package:purse_manager/state/karigar_store.dart';
import 'package:purse_manager/state/lot_store.dart';
import 'package:purse_manager/ui/karigar/karigar_form_page.dart';
import 'package:purse_manager/ui/lot/receipt_form_page.dart';
import 'package:purse_manager/ui/shop/shop_details_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Widget _wrapTestApp({
  required Widget home,
  Locale locale = const Locale('en'),
  List<ChangeNotifierProvider>? providers,
  List<Provider>? plainProviders,
}) {
  final app = MaterialApp(
    theme: buildAppTheme(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
  if ((providers == null || providers.isEmpty) &&
      (plainProviders == null || plainProviders.isEmpty)) {
    return app;
  }
  return MultiProvider(
    providers: [
      ...?plainProviders,
      ...?providers,
    ],
    child: app,
  );
}

void main() {
  sqfliteFfiInit();

  setUpAll(() async {
    await initializeDateFormatting();
  });

  tearDown(() {
    Dates.locale = 'en';
  });

  for (final code in ['en', 'gu']) {
    testWidgets('receipt form shows full piecesTooMany error on 360px screen ($code)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = (await tester.runAsync(
        () => AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath),
      ))!;
      addTearDown(() async => db.close());

      final karigarStore = KarigarStore(KarigarRepository(db));
      final lotStore = LotStore(LotRepository(db), ReceiptRepository(db));
      late Lot createdLot;
      await tester.runAsync(() async {
        final kid = await KarigarRepository(db).save(const Karigar(name: 'Meena'));
        final lid = await LotRepository(db).create(
          Lot(
            karigarId: kid,
            billNo: '1',
            issueDate: DateTime(2026, 12, 1),
            items: const [LotItem(name: 'Purse', qtyIssued: 10, ratePaise: 5000)],
          ),
        );
        createdLot = (await LotRepository(db).get(lid))!;
      });

      final loc = lookupAppLocalizations(Locale(code));
      await tester.pumpWidget(
        _wrapTestApp(
          locale: Locale(code),
          providers: [
            ChangeNotifierProvider<KarigarStore>.value(value: karigarStore),
            ChangeNotifierProvider<LotStore>.value(value: lotStore),
          ],
          home: ReceiptFormPage(lot: createdLot),
        ),
      );
      await tester.pumpAndSettle();

      // Enter 12 in Good (pending is 10).
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '12');
      await tester.pumpAndSettle();

      final expectedMsg = loc.piecesTooMany(10);
      expect(find.text(expectedMsg), findsOneWidget);
      final textWidget = tester.widget<Text>(find.text(expectedMsg));
      expect(textWidget.overflow, isNot(TextOverflow.ellipsis));

      // Invalid entry must show Rs 0 instead of 12 * 50.
      expect(find.text(loc.receiptEarns('₹0')), findsOneWidget);
    });
  }

  testWidgets('shop details edits name & phone and clears errors on fix without Save', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = (await tester.runAsync(
      () => AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath),
    ))!;
    addTearDown(() async => db.close());

    final bills = BillRepository(db);
    final loc = lookupAppLocalizations(const Locale('en'));

    await tester.pumpWidget(
      _wrapTestApp(
        plainProviders: [Provider<BillRepository>.value(value: bills)],
        home: const ShopDetailsPage(),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    final nameField = find.byType(TextFormField).at(0);
    final phoneField = find.byType(TextFormField).at(1);

    // Clear name -> required error appears immediately (AutovalidateMode.onUserInteraction).
    await tester.enterText(nameField, '');
    await tester.pumpAndSettle();
    expect(find.text(loc.shopNameRequired), findsOneWidget);

    // Fix name -> error disappears immediately without pressing Save.
    await tester.enterText(nameField, 'New Gayatri Shop');
    await tester.pumpAndSettle();
    expect(find.text(loc.shopNameRequired), findsNothing);

    // Enter invalid phone -> error appears; fix phone -> error disappears without Save.
    await tester.enterText(phoneField, '123');
    await tester.pumpAndSettle();
    expect(find.text(loc.phoneInvalid), findsOneWidget);

    await tester.enterText(phoneField, '9876543210');
    await tester.pumpAndSettle();
    expect(find.text(loc.phoneInvalid), findsNothing);

    // Save and verify repository persisted both.
    await tester.tap(find.text(loc.save));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    final saved = await tester.runAsync(() => bills.shop());
    expect(saved!.name, 'New Gayatri Shop');
    expect(saved.phone, '9876543210');
  });

  testWidgets('karigar form unsaved changes guard: untouched pops, dirty asks, saved pops', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = (await tester.runAsync(
      () => AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath),
    ))!;
    addTearDown(() async => db.close());

    final karigarStore = KarigarStore(KarigarRepository(db));
    final loc = lookupAppLocalizations(const Locale('en'));

    Future<void> openForm(WidgetTester tester) async {
      await tester.pumpWidget(
        _wrapTestApp(
          providers: [ChangeNotifierProvider<KarigarStore>.value(value: karigarStore)],
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const KarigarFormPage()),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    // 1. Untouched form -> Back pops with no dialog.
    await openForm(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(loc.discardChangesTitle), findsNothing);
    expect(find.text('Open'), findsOneWidget);

    // 2. Dirty form -> Back shows discard dialog; Keep editing stays; Discard leaves.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Meena');
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(loc.discardChangesTitle), findsOneWidget);

    await tester.tap(find.text(loc.keepEditing));
    await tester.pumpAndSettle();
    expect(find.text(loc.discardChangesTitle), findsNothing);
    expect(find.byType(KarigarFormPage), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.discard));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);

    // 3. After successful Save -> pops with no dialog.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Meena');
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.save));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text(loc.discardChangesTitle), findsNothing);
    expect(find.text('Open'), findsOneWidget);
  });
}
