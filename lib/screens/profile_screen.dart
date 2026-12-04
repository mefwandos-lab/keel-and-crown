import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/app_services.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import 'legal.dart';
import 'score_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.user});
  final AppUser user;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool? _optIn;
  bool? _share;
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final n = _name.text.trim();
    if (n.isEmpty) return;
    await context.read<AppServices>().bottles.updateProfile(widget.user.uid, {
      'judgeName': n,
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Judge name saved.')));
  }

  @override
  void initState() {
    super.initState();
    context.read<AppServices>().bottles.profile(widget.user.uid).then((p) {
      if (!mounted) return;
      setState(() {
        _optIn = p['helpShapeBatches'] == true;
        _share = p['shareScores'] != false;
        _name.text = defaultJudgeName(widget.user, p);
      });
    });
  }

  Future<void> _setOptIn(bool v) async {
    setState(() => _optIn = v);
    await context.read<AppServices>().bottles.updateProfile(widget.user.uid, {
      'helpShapeBatches': v,
      'helpShapeBatchesUpdatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _deleteAccount() async {
    final pw = await showDialog<String>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (pw == null || !mounted) return;
    try {
      await context.read<AppServices>().deleteAccount(pw);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final services = context.read<AppServices>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: Icon(Icons.person, color: skin.header),
            title: Text(widget.user.email),
            subtitle: Text(services.isDemo ? 'Demo account' : 'Signed in'),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('judgeName'),
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Your judge name',
                      helperText: 'Shown on your score entries',
                    ),
                    onSubmitted: (_) => _saveName(),
                  ),
                ),
                IconButton(onPressed: _saveName, icon: const Icon(Icons.check)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile(
            title: const Text('Add my scores to the Community Score'),
            subtitle: const Text(
              'Your own score for each bottle counts toward its community '
              'average. Anonymous: no name or email is shared.',
            ),
            value: _share ?? true,
            onChanged: _share == null
                ? null
                : (v) async {
                    setState(() => _share = v);
                    await services.setShareScores(widget.user.uid, v);
                  },
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile(
            title: const Text('Help Shape Future Batches'),
            subtitle: const Text(
              'Let Keel & Crown use your scores and tasting tags, combined '
              'with other members\' and never sold, to guide future '
              'products. Off unless you turn it on.',
            ),
            value: _optIn ?? false,
            onChanged: _optIn == null ? null : _setOptIn,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy Policy'),
                onTap: () => showPrivacyPolicy(context),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Sign out'),
                onTap: services.auth.signOut,
              ),
              ListTile(
                key: const Key('deleteAccount'),
                leading: Icon(
                  Icons.delete_forever,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Delete account',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: _deleteAccount,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Please drink responsibly.',
          textAlign: TextAlign.center,
          style: TextStyle(color: skin.inkSoft),
        ),
      ],
    );
  }
}

/// Returns the entered password, or null when cancelled.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Delete your account?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'This permanently deletes your account, every bottle, '
          'photo and score. It cannot be undone.',
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('deletePassword'),
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Confirm your password'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('confirmDelete'),
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
        onPressed: () => Navigator.pop(context, _password.text),
        child: const Text('Delete forever'),
      ),
    ],
  );
}
