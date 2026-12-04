import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/alcohol_type.dart';
import '../models/bottle.dart';
import '../services/app_services.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'bottle_form_screen.dart';
import 'score_screen.dart';

/// Hero zone plus tabs (Addendum 5.1a). Cocktails and community tabs
/// arrive in Phase 2.
class BottleDetailScreen extends StatefulWidget {
  const BottleDetailScreen({
    super.key,
    required this.user,
    required this.bottleId,
  });
  final AppUser user;
  final String bottleId;

  @override
  State<BottleDetailScreen> createState() => _BottleDetailScreenState();
}

class _BottleDetailScreenState extends State<BottleDetailScreen> {
  late final Stream<List<Bottle>> _stream = context
      .read<AppServices>()
      .bottles
      .watch(widget.user.uid);

  Future<void> _delete(Bottle b, List<Bottle> all) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete bottle?'),
        content: Text('${b.displayName} and its score will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final services = context.read<AppServices>();
    Navigator.of(context).pop();
    if (b.photoPath != null) await services.photos.delete(b.photoPath!);
    await services.bottles.delete(widget.user.uid, b.id);
  }

  void _edit(Bottle b, List<Bottle> all, {bool duplicate = false}) {
    final services = context.read<AppServices>();
    final copy = duplicate
        ? Bottle.fromMap(services.bottles.newId(), b.toMap()).copyWith(
            quantity: 1,
            score: () => null,
            photoUrl: () => null,
            photoPath: () => null,
          )
        : null;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => duplicate
            ? BottleFormScreen(user: widget.user, existing: all, prefill: copy)
            : BottleFormScreen(user: widget.user, bottle: b, existing: all),
      ),
    );
  }

  void _score(Bottle b) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ScoreScreen(user: widget.user, bottle: b),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Bottle>>(
      stream: _stream,
      builder: (context, snap) {
        final all = snap.data ?? const <Bottle>[];
        final b = all.where((x) => x.id == widget.bottleId).firstOrNull;
        if (b == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: snap.hasData
                  ? const Text('This bottle was removed.')
                  : const CircularProgressIndicator(),
            ),
          );
        }
        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                b.displayName.toUpperCase(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit),
                  onPressed: () => _edit(b, all),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) => switch (v) {
                    'duplicate' => _edit(b, all, duplicate: true),
                    'delete' => _delete(b, all),
                    _ => null,
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'DETAILS'),
                  Tab(text: 'TASTING'),
                  Tab(text: 'SCORE'),
                ],
              ),
            ),
            body: Column(
              children: [
                _Hero(bottle: b, onScore: () => _score(b)),
                Expanded(
                  child: TabBarView(
                    children: [
                      _DetailsTab(bottle: b),
                      _TastingTab(bottle: b),
                      _ScoreTab(bottle: b, onScore: () => _score(b)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.bottle, required this.onScore});
  final Bottle bottle;
  final VoidCallback onScore;

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final b = bottle;
    final fill = switch (b.fillStatus) {
      FillStatus.opened => '${b.fillPercent ?? '?'}% full',
      _ => b.fillStatus.label,
    };
    return Container(
      color: skin.parchmentDeep.withValues(alpha: 0.5),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BottlePhoto(bottle: b, size: 120),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Chip(
                      label: Text(b.type.label),
                      visualDensity: VisualDensity.compact,
                    ),
                    Chip(
                      label: Text(b.role.label),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  [
                    if (b.volumeMl != null) '${b.volumeMl}ml',
                    fill,
                    'Qty ${b.quantity}',
                  ].join(' · '),
                ),
                if (b.fillStatus == FillStatus.opened &&
                    b.fillPercent != null) ...[
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: b.fillPercent! / 100,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                    color: skin.border,
                    backgroundColor: skin.parchment,
                  ),
                ],
                const SizedBox(height: 10),
                TextButton.icon(
                  key: const Key('scoreIt'),
                  onPressed: onScore,
                  icon: const Icon(Icons.edit_note),
                  label: Text(b.score == null ? 'SCORE IT' : 'RESCORE'),
                ),
              ],
            ),
          ),
          ScoreSeal(
            text: b.score == null ? '—' : b.score!.total.toStringAsFixed(0),
            caption: 'MY SCORE',
            size: 68,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: TextStyle(color: KcSkin.of(context).inkSoft),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _DetailsTab extends StatelessWidget {
  const _DetailsTab({required this.bottle});
  final Bottle bottle;

  @override
  Widget build(BuildContext context) {
    final b = bottle;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Row(
          'ABV / Proof',
          b.abv == null
              ? '—'
              : '${b.abv}% · ${b.proof!.toStringAsFixed(1)} proof',
        ),
        _Row('Volume', b.volumeMl == null ? '—' : '${b.volumeMl} ml'),
        _Row('Retail price', money(b.retailPrice)),
        _Row('Secondary price', money(b.secondaryPrice)),
        _Row('Date acquired', shortDate(b.dateAcquired)),
        _Row('Date opened', shortDate(b.dateOpened)),
        for (final e in b.production.entries) _Row(e.key, e.value),
        if (b.additiveFree != null)
          _Row('Additive-free', b.additiveFree! ? 'Yes' : 'No'),
        _Row('Inventory #', '${b.type.label} #${b.inventoryNumber}'),
        if (b.notes.isNotEmpty) ...[
          const SectionTitle('Personal notes'),
          Text(b.notes),
        ],
      ],
    );
  }
}

class _TastingTab extends StatelessWidget {
  const _TastingTab({required this.bottle});
  final Bottle bottle;

  @override
  Widget build(BuildContext context) {
    final b = bottle;
    Widget tags(List<String> t) => t.isEmpty
        ? const SizedBox.shrink()
        : Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final x in t)
                Chip(label: Text(x), visualDensity: VisualDensity.compact),
            ],
          );
    if (b.role.usesTastingNotes) {
      final empty =
          b.nose.isEmpty &&
          b.palate.isEmpty &&
          b.finish.isEmpty &&
          b.tastingTags.isEmpty;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (empty) const Text('No tasting notes yet. Tap edit to add them.'),
          if (b.nose.isNotEmpty) _Row('Nose', b.nose),
          if (b.palate.isNotEmpty) _Row('Palate', b.palate),
          if (b.finish.isNotEmpty) _Row('Finish', b.finish),
          const SizedBox(height: 8),
          tags(b.tastingTags),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Row(
          'Sweetness',
          b.sweetness == null ? '—' : sweetnessScale[b.sweetness!],
        ),
        _Row('Body', b.body == null ? '—' : bodyScale[b.body!]),
        const SizedBox(height: 8),
        tags(b.flavorTags),
      ],
    );
  }
}

class _ScoreTab extends StatelessWidget {
  const _ScoreTab({required this.bottle, required this.onScore});
  final Bottle bottle;
  final VoidCallback onScore;

  @override
  Widget build(BuildContext context) {
    final s = bottle.score;
    if (s == null) {
      return Center(
        child: FilledButton.icon(
          onPressed: onScore,
          icon: const Icon(Icons.edit_note),
          label: const Text('Score this bottle'),
        ),
      );
    }
    final system = s.system;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Row('Total', s.display),
        _Row('Scored on', shortDate(s.scoredAt)),
        const Divider(),
        for (final c in system?.criteria ?? const [])
          if (s.values[c.id] != null)
            _Row(
              c.label,
              '${s.values[c.id]!.toStringAsFixed(c.step < 1 ? 1 : 0)} / ${c.max.toStringAsFixed(0)}',
            ),
        if (system == null)
          for (final e in s.values.entries)
            _Row(e.key, e.value.toStringAsFixed(1)),
      ],
    );
  }
}
