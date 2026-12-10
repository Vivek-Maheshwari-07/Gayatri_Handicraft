import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/dates.dart';
import '../l10n/app_localizations.dart';
import '../state/backup_store.dart';
import '../state/locale_store.dart';
import '../state/online_backup_store.dart';
import 'backup/backup_page.dart';
import 'backup/online_backup_page.dart';
import 'helper/helper_list_page.dart';
import 'home/overview_page.dart';
import 'karigar/karigar_list_page.dart';
import 'report/report_page.dart';
import 'shop/shop_details_page.dart';

/// Bottom navigation: Home, Karigars, Helpers, More.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    const pages = <Widget>[
      OverviewPage(),
      KarigarListPage(),
      HelperListPage(),
      _MorePage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: t.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups),
            label: t.navKarigar,
          ),
          NavigationDestination(
            icon: const Icon(Icons.engineering_outlined),
            selectedIcon: const Icon(Icons.engineering),
            label: t.navHelpers,
          ),
          NavigationDestination(
            icon: const Icon(Icons.more_horiz),
            label: t.navMore,
          ),
        ],
      ),
    );
  }
}

class _MorePage extends StatelessWidget {
  const _MorePage();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final last = context.watch<BackupStore>().lastBackup;
    final lastOnline = context.watch<OnlineBackupStore>().lastOnline;
    final localeStore = context.watch<LocaleStore>();
    final isGu = localeStore.locale.languageCode == 'gu';
    return Scaffold(
      appBar: AppBar(title: Text(t.moreTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(t.shopDetails),
              subtitle: Text('${t.shopName} • ${t.shopPhone}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ShopDetailsPage()),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.bar_chart),
              title: Text(t.reportsTitle),
              subtitle: Text(t.reportsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ReportPage()),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: Text(t.backupTitle),
              subtitle: Text(
                last == null ? t.backupNever : t.backupLastOn(Dates.display(last)),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BackupPage()),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_done_outlined),
              title: Text(t.onlineBackupTitle),
              subtitle: Text(
                lastOnline == null
                    ? t.onlineBackupNotSetUp
                    : t.onlineBackupLastOn(Dates.display(lastOnline)),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const OnlineBackupPage()),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.language),
              title: Text(t.languageTitle),
              subtitle: Text(isGu ? t.languageGujarati : t.languageEnglish),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _pickLanguage(context, localeStore, t),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickLanguage(
    BuildContext context,
    LocaleStore localeStore,
    AppLocalizations t,
  ) async {
    final current = localeStore.locale.languageCode;
    final picked = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.languageTitle),
        content: RadioGroup<String>(
          groupValue: current,
          onChanged: (value) => Navigator.of(dialogContext).pop(value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                value: 'en',
                title: Text(t.languageEnglish),
              ),
              RadioListTile<String>(
                value: 'gu',
                title: Text(t.languageGujarati),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t.cancel),
          ),
        ],
      ),
    );
    if (picked != null && picked != current) {
      await localeStore.setLanguage(picked);
    }
  }
}
