import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../data/backup_service.dart';
import '../../data/supabase_backup_service.dart';
import '../../l10n/app_localizations.dart';
import '../../state/online_backup_store.dart';
import 'restore_dialog.dart';

/// Configure Supabase, sign in, back up online, and restore from online copies.
class OnlineBackupPage extends StatefulWidget {
  const OnlineBackupPage({super.key});

  @override
  State<OnlineBackupPage> createState() => _OnlineBackupPageState();
}

class _OnlineBackupPageState extends State<OnlineBackupPage> {
  late final TextEditingController _urlController;
  late final TextEditingController _keyController;
  late final TextEditingController _emailController;
  final TextEditingController _passwordController = TextEditingController();
  bool _obscureKey = true;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    final config = context.read<OnlineBackupStore>().config;
    _urlController = TextEditingController(text: config.url);
    _keyController = TextEditingController(text: config.anonKey);
    _emailController = TextEditingController(text: config.email);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _keyController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _problemText(AppLocalizations t, SupabaseProblem problem) => switch (problem) {
    SupabaseProblem.noInternet => t.onlineBackupErrNoInternet,
    SupabaseProblem.wrongPassword => t.onlineBackupErrWrongPassword,
    SupabaseProblem.invalidKey => t.onlineBackupErrInvalidKey,
    SupabaseProblem.sessionExpired => t.onlineBackupErrSessionExpired,
    SupabaseProblem.notConfigured => t.onlineBackupErrNotConfigured,
    SupabaseProblem.bucketMissingOrDenied => t.onlineBackupErrBucket,
    SupabaseProblem.tooLarge => t.onlineBackupErrTooLarge,
    SupabaseProblem.server => t.onlineBackupErrServer,
    SupabaseProblem.unknown => t.onlineBackupErrUnknown,
  };

  SupabaseConfig _readFormConfig() => SupabaseConfig.normalized(
    url: _urlController.text,
    anonKey: _keyController.text,
    email: _emailController.text,
  );

  Future<void> _signIn() async {
    final t = AppLocalizations.of(context);
    final store = context.read<OnlineBackupStore>();
    final config = _readFormConfig();
    if (!config.isValid) {
      _say(t.onlineBackupInvalidConfig);
      return;
    }
    final password = _passwordController.text;
    if (password.isEmpty) {
      _say(t.onlineBackupPasswordRequired);
      return;
    }
    await store.saveConfig(config);
    final ok = await store.signIn(password);
    if (!mounted) return;
    if (ok) {
      _passwordController.clear();
      _say(t.onlineBackupSignedInOk);
    } else if (store.problem != null) {
      _say(_problemText(t, store.problem!));
    }
  }

  Future<void> _backUpNow() async {
    final t = AppLocalizations.of(context);
    final store = context.read<OnlineBackupStore>();
    final ok = await store.backUpNow();
    if (!mounted) return;
    if (ok) {
      _say(t.onlineBackupDone);
    } else if (store.problem != null) {
      _say(_problemText(t, store.problem!));
    }
  }

  Future<void> _refresh() async {
    final t = AppLocalizations.of(context);
    final store = context.read<OnlineBackupStore>();
    final ok = await store.refreshList();
    if (!mounted) return;
    if (!ok && store.problem != null) {
      _say(_problemText(t, store.problem!));
    }
  }

  Future<void> _restoreCopy(String name) async {
    final t = AppLocalizations.of(context);
    final store = context.read<OnlineBackupStore>();

    final (String, BackupSummary)? prepared;
    try {
      prepared = await store.prepareRestore(name);
    } on BackupException catch (e) {
      if (mounted) _say(backupProblemMessage(t, e.reason));
      return;
    } catch (_) {
      if (mounted) _say(t.restoreBadFile);
      return;
    }
    if (!mounted) return;
    if (prepared == null) {
      if (store.problem != null) _say(_problemText(t, store.problem!));
      return;
    }

    final (json, summary) = prepared;
    final confirmed = await confirmRestoreDialog(context, summary);
    if (!confirmed || !mounted) return;

    final ok = await store.applyRestore(json);
    if (!mounted) return;
    if (ok) {
      _say(t.restoreDone);
    } else {
      _say(t.restoreFailed);
    }
  }

  Future<void> _signOut() async {
    final t = AppLocalizations.of(context);
    await context.read<OnlineBackupStore>().signOut();
    if (mounted) _say(t.onlineBackupSignedOutOk);
  }

  String _formatSize(int? bytes) {
    if (bytes == null) return '';
    if (bytes < 1024) return '$bytes B';
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final store = context.watch<OnlineBackupStore>();
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final last = store.lastOnline;
    final busy = store.busy;
    final copies = store.copies;
    final latestTarget = copies.isEmpty
        ? SupabaseBackupService.latestFileName
        : copies.any((c) => c.name == SupabaseBackupService.latestFileName)
        ? SupabaseBackupService.latestFileName
        : copies.first.name;

    return Scaffold(
      appBar: AppBar(title: Text(t.onlineBackupTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          store.signedIn ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                          color: store.signedIn ? Colors.green.shade700 : scheme.outline,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            last == null
                                ? t.onlineBackupNotSetUp
                                : t.onlineBackupLastOn(Dates.display(last)),
                            style: text.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(t.onlineBackupHelp),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              enabled: !busy,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: t.onlineBackupUrl,
                hintText: 'https://xxxx.supabase.co',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _keyController,
              enabled: !busy,
              obscureText: _obscureKey,
              decoration: InputDecoration(
                labelText: t.onlineBackupAnonKey,
                suffixIcon: IconButton(
                  icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscureKey = !_obscureKey),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: t.onlineBackupEmail),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              enabled: !busy,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: t.onlineBackupPassword,
                helperText: t.onlineBackupPasswordHint,
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: busy ? null : _signIn,
              icon: const Icon(Icons.login),
              label: Text(t.onlineBackupSignIn),
            ),
            if (store.signedIn) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: busy ? null : _backUpNow,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: Text(t.onlineBackupNow),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                onPressed: busy ? null : () => _restoreCopy(latestTarget),
                icon: const Icon(Icons.cloud_download_outlined),
                label: Text(t.onlineBackupRestore),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: busy ? null : _signOut,
                icon: const Icon(Icons.logout),
                label: Text(t.onlineBackupSignOut),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(t.onlineBackupCopies, style: text.titleMedium),
                  TextButton.icon(
                    onPressed: busy ? null : _refresh,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: Text(t.onlineBackupRefresh),
                  ),
                ],
              ),
              if (copies.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(t.onlineBackupNoCopies, style: text.bodyMedium),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(t.onlineBackupChooseCopy, style: text.bodySmall),
                ),
                for (final c in copies) ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text(c.name),
                      subtitle: Text(
                        [
                          if (c.createdAt != null) Dates.display(c.createdAt!),
                          if (c.sizeBytes != null) _formatSize(c.sizeBytes),
                        ].join(' • '),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: busy ? null : () => _restoreCopy(c.name),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ],
            if (busy)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}
