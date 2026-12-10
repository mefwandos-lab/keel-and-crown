import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/alcohol_type.dart';
import '../models/bottle.dart';
import '../models/scoring.dart';
import '../services/app_services.dart';
import '../services/community_scores.dart';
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
    await services.deleteBottle(widget.user.uid, b);
  }

  void _edit(Bottle b, List<Bottle> all, {bool duplicate = false}) {
    final services = context.read<AppServices>();
    final copy = duplicate
        ? Bottle.fromMap(services.bottles.newId(), b.toMap()).copyWith(
            quantity: 1,
            scores: const [],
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

  void _toCellar(Bottle b, List<Bottle> all) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => BottleFormScreen(
        user: widget.user,
        bottle: b,
        existing: all,
        toCellar: true,
      ),
    ),
  );

  void _score(Bottle b, [String? judge]) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ScoreScreen(user: widget.user, bottle: b, judge: judge),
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
                style: const TextStyle(fontSize: 17, height: 1.15),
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
                    'toCellar' => _toCellar(b, all),
                    'delete' => _delete(b, all),
                    _ => null,
                  },
                  itemBuilder: (_) => [
                    if (b.isPour)
                      const PopupMenuItem(
                        value: 'toCellar',
                        child: Text('I bought this: add to cellar'),
                      ),
                    const PopupMenuItem(
                      value: 'duplicate',
                      child: Text('Duplicate'),
                    ),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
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
                _ScoreStrip(bottle: b),
                Expanded(
                  child: TabBarView(
                    children: [
                      _DetailsTab(bottle: b),
                      _TastingTab(bottle: b),
                      _ScoreTab(
                        bottle: b,
                        onScore: (judge) => _score(b, judge),
                        onDeleteEntry: (e) =>
                            context.read<AppServices>().saveBottle(
                              widget.user.uid,
                              b.copyWith(
                                scores: b.scores
                                    .where((x) => x.id != e.id)
                                    .toList(),
                              ),
                            ),
                      ),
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
                  b.isPour
                      ? [
                          'Pour',
                          if (b.whereTasted.isNotEmpty) b.whereTasted,
                        ].join(' · ')
                      : [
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
                  label: Text(b.scores.isEmpty ? 'SCORE IT' : 'ADD A SCORE'),
                ),
              ],
            ),
          ),
          ScoreSeal(
            text: b.headlineScore?.totalLabel ?? '—',
            caption: b.headlineScore?.tier.label.toUpperCase() ?? 'UNSCORED',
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
        if (b.isPour) ...[
          _Row('Where you had it', b.whereTasted.isEmpty ? '—' : b.whereTasted),
          if (b.subStyle.isNotEmpty) _Row('Sub-style', b.subStyle),
          _Row('Retail price', money(b.retailPrice)),
          _Row('Secondary price', money(b.secondaryPrice)),
          for (final e in b.production.entries) _Row(e.key, e.value),
        ] else ...[
          _Row('Volume', b.volumeMl == null ? '—' : '${b.volumeMl} ml'),
          if (b.subStyle.isNotEmpty) _Row('Sub-style', b.subStyle),
          _Row('Retail price', money(b.retailPrice)),
          _Row('Price paid', money(b.pricePaid)),
          if (b.whereBought.isNotEmpty) _Row('Where bought', b.whereBought),
          _Row('Secondary price', money(b.secondaryPrice)),
          _Row('Date acquired', shortDate(b.dateAcquired)),
          _Row('Date opened', shortDate(b.dateOpened)),
          for (final e in b.production.entries) _Row(e.key, e.value),
          _Row('Inventory #', '${b.type.label} #${b.inventoryNumber}'),
        ],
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
  const _ScoreTab({
    required this.bottle,
    required this.onScore,
    required this.onDeleteEntry,
  });
  final Bottle bottle;
  final void Function(String? judge) onScore;
  final ValueChanged<ScoreEntry> onDeleteEntry;

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final summary = bottle.headlineScore;
    if (summary == null) {
      return Center(
        child: FilledButton.icon(
          onPressed: () => onScore(null),
          icon: const Icon(Icons.edit_note),
          label: const Text('Score this bottle'),
        ),
      );
    }
    final current = summary.current;
    final currentIds = current.map((e) => e.id).toSet();
    final history =
        bottle.scores.where((e) => !currentIds.contains(e.id)).toList()
          ..sort((a, b) => b.id.compareTo(a.id));
    final twins = <String>[
      for (var i = 0; i < current.length; i++)
        for (var j = i + 1; j < current.length; j++)
          if (current[i].sameScoresAs(current[j]))
            '${current[i].judge} and ${current[j].judge}',
    ];
    String avg(double v) => formatScore(v);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${summary.totalLabel} / 100 · ${summary.tier.label}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          '${summary.judges > 1 ? 'Group score' : 'Score'} · '
          'Liquid ${avg(summary.liquid)} / 85 · Value ${avg(summary.value)} / 10'
          ' · ${summary.judges} judge${summary.judges == 1 ? '' : 's'}',
          style: TextStyle(color: skin.inkSoft),
        ),
        for (final t in twins)
          Card(
            color: skin.parchmentDeep,
            child: ListTile(
              leading: Icon(Icons.warning_amber, color: skin.seal),
              title: Text(
                '$t have identical scores. Check for a '
                'duplicate entry.',
              ),
            ),
          ),
        const SectionTitle('Average by criterion'),
        for (final c in Criterion.values)
          _Row(c.label, '${avg(summary.average(c))} / ${c.max}'),
        const SectionTitle('Judges'),
        for (final e in current)
          _EntryTile(
            entry: e,
            onRescore: () => onScore(e.byOwner ? null : e.judge),
            onDelete: () => onDeleteEntry(e),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => onScore(null),
          icon: const Icon(Icons.person_add),
          label: const Text('Add a guest judge\'s score'),
        ),
        if (history.isNotEmpty) ...[
          const SectionTitle('Earlier scores (not current)'),
          for (final e in history)
            _EntryTile(entry: e, onDelete: () => onDeleteEntry(e)),
        ],
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.onDelete,
    this.onRescore,
  });
  final ScoreEntry entry;
  final VoidCallback onDelete;
  final VoidCallback? onRescore;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    return Card(
      child: ExpansionTile(
        title: Text(
          '${e.byOwner ? 'Me (${e.judge})' : e.judge} · '
          '${e.total} · ${e.tier.label}',
        ),
        subtitle: Text(
          '${shortDate(e.date)}${e.blind ? ' · blind' : ''}'
          ' · Liquid ${e.liquid}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        children: [
          Text(
            Criterion.values.map((c) => '${c.label} ${e.score(c)}').join(' · '),
          ),
          if (e.notes.isNotEmpty) ...[const SizedBox(height: 6), Text(e.notes)],
          if (e.worthDiscussing.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Worth discussing: ${e.worthDiscussing}'),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (onRescore != null)
                TextButton(onPressed: onRescore, child: const Text('Rescore')),
              TextButton(
                onPressed: onDelete,
                child: const Text('Delete entry'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// My Score, Group Score (judges on this phone) and Community Score.
class _ScoreStrip extends StatefulWidget {
  const _ScoreStrip({required this.bottle});
  final Bottle bottle;

  @override
  State<_ScoreStrip> createState() => _ScoreStripState();
}

class _ScoreStripState extends State<_ScoreStrip> {
  late Future<CommunityScore?> _community = _fetch();
  String _key = '';
  double? _mine;

  Future<CommunityScore?> _fetch() {
    _key = widget.bottle.productKey;
    _mine = widget.bottle.myScore?.total;
    return context.read<AppServices>().community.fetch(_key);
  }

  @override
  void didUpdateWidget(_ScoreStrip old) {
    super.didUpdateWidget(old);
    if (widget.bottle.productKey != _key ||
        widget.bottle.myScore?.total != _mine) {
      _community = _fetch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final b = widget.bottle;
    Widget cell(String label, String value, String sub, {Key? key}) => Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 0.8,
              color: skin.inkSoft,
            ),
          ),
          Text(value, key: key, style: Theme.of(context).textTheme.titleLarge),
          Text(sub, style: TextStyle(fontSize: 11, color: skin.inkSoft)),
        ],
      ),
    );
    final mine = b.myScore;
    final group = b.groupScore;
    return Container(
      color: skin.parchmentDeep.withValues(alpha: 0.3),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          cell(
            'MY SCORE',
            mine?.totalLabel ?? '—',
            mine?.tier.label ?? 'Not scored',
          ),
          if (group != null)
            cell(
              'GROUP',
              group.totalLabel,
              '${group.tier.label} · ${group.judges} judges',
            ),
          FutureBuilder<CommunityScore?>(
            future: _community,
            builder: (_, snap) {
              final c = snap.data;
              return cell(
                'COMMUNITY',
                c == null ? '—' : formatScore(c.average),
                c == null
                    ? (snap.connectionState == ConnectionState.done
                          ? 'No scores yet'
                          : '…')
                    : '${Tier.of(c.average).label} · ${c.count} '
                          '${c.count == 1 ? 'person' : 'people'}',
                key: const Key('communityScore'),
              );
            },
          ),
        ],
      ),
    );
  }
}
