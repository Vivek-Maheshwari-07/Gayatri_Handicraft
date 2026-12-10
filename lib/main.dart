import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/app_database.dart';
import 'data/backup_files.dart';
import 'data/backup_service.dart';
import 'data/bill_repository.dart';
import 'data/helper_repository.dart';
import 'data/karigar_repository.dart';
import 'data/ledger_repository.dart';
import 'data/lot_repository.dart';
import 'data/receipt_repository.dart';
import 'data/report_repository.dart';
import 'data/settings_repository.dart';
import 'data/supabase_backup_service.dart';
import 'l10n/app_localizations.dart';
import 'state/backup_store.dart';
import 'state/helper_store.dart';
import 'state/karigar_store.dart';
import 'state/ledger_store.dart';
import 'state/locale_store.dart';
import 'state/lot_store.dart';
import 'state/online_backup_store.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final db = await AppDatabase.open();
  final settingsRepository = SettingsRepository(db);
  final localeStore = LocaleStore(settingsRepository);
  await localeStore.load();
  final karigarStore = KarigarStore(KarigarRepository(db))..load();
  final lotStore = LotStore(
    LotRepository(db),
    ReceiptRepository(db),
    onChanged: karigarStore.load,
  );
  final ledgerStore = LedgerStore(LedgerRepository(db), onChanged: karigarStore.load);
  final helperRepository = HelperRepository(db);
  final helperStore = HelperStore(helperRepository)..load();
  final backupService = BackupService(db);
  Future<void> reloadAll() async {
    await karigarStore.load();
    await helperStore.load();
  }

  final backupStore = BackupStore(
    backupService,
    const DeviceBackupFiles(),
    onRestored: reloadAll,
  )..load();
  final onlineBackupStore = OnlineBackupStore(
    SupabaseBackupService(client: http.Client(), settings: settingsRepository),
    backupService,
    onRestored: reloadAll,
  )..load();
  runApp(
    PurseManagerApp(
      karigarStore: karigarStore,
      lotStore: lotStore,
      ledgerStore: ledgerStore,
      billRepository: BillRepository(db),
      helperStore: helperStore,
      helperRepository: helperRepository,
      reportRepository: ReportRepository(db),
      backupStore: backupStore,
      onlineBackupStore: onlineBackupStore,
      localeStore: localeStore,
    ),
  );
}

class PurseManagerApp extends StatelessWidget {
  const PurseManagerApp({
    super.key,
    required this.karigarStore,
    required this.lotStore,
    required this.ledgerStore,
    required this.billRepository,
    required this.helperStore,
    required this.helperRepository,
    required this.reportRepository,
    required this.backupStore,
    required this.onlineBackupStore,
    required this.localeStore,
  });

  final KarigarStore karigarStore;
  final LotStore lotStore;
  final LedgerStore ledgerStore;
  final BillRepository billRepository;
  final HelperStore helperStore;
  final HelperRepository helperRepository;
  final ReportRepository reportRepository;
  final BackupStore backupStore;
  final OnlineBackupStore onlineBackupStore;
  final LocaleStore localeStore;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<KarigarStore>.value(value: karigarStore),
        ChangeNotifierProvider<LotStore>.value(value: lotStore),
        ChangeNotifierProvider<LedgerStore>.value(value: ledgerStore),
        Provider<BillRepository>.value(value: billRepository),
        ChangeNotifierProvider<HelperStore>.value(value: helperStore),
        Provider<HelperRepository>.value(value: helperRepository),
        Provider<ReportRepository>.value(value: reportRepository),
        ChangeNotifierProvider<BackupStore>.value(value: backupStore),
        ChangeNotifierProvider<OnlineBackupStore>.value(value: onlineBackupStore),
        ChangeNotifierProvider<LocaleStore>.value(value: localeStore),
      ],
      child: Consumer<LocaleStore>(
        builder: (context, locale, _) => MaterialApp(
          locale: locale.locale,
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          theme: buildAppTheme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HomeShell(),
        ),
      ),
    );
  }
}
