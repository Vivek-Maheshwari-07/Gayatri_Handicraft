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
import 'l10n/app_localizations.dart';
import 'state/backup_store.dart';
import 'state/helper_store.dart';
import 'state/karigar_store.dart';
import 'state/ledger_store.dart';
import 'state/lot_store.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.open();
  final karigarStore = KarigarStore(KarigarRepository(db))..load();
  final lotStore = LotStore(
    LotRepository(db),
    ReceiptRepository(db),
    onChanged: karigarStore.load,
  );
  final ledgerStore = LedgerStore(LedgerRepository(db), onChanged: karigarStore.load);
  final helperRepository = HelperRepository(db);
  final helperStore = HelperStore(helperRepository)..load();
  final backupStore = BackupStore(
    BackupService(db),
    const DeviceBackupFiles(),
    onRestored: () async {
      await karigarStore.load();
      await helperStore.load();
    },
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
  });

  final KarigarStore karigarStore;
  final LotStore lotStore;
  final LedgerStore ledgerStore;
  final BillRepository billRepository;
  final HelperStore helperStore;
  final HelperRepository helperRepository;
  final ReportRepository reportRepository;
  final BackupStore backupStore;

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
      ],
      child: MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: buildAppTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HomeShell(),
      ),
    );
  }
}
