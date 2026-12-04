import 'package:material_ui/material_ui.dart';

import '../models/alcohol_type.dart';
import '../models/bottle.dart';
import '../models/scoring.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'inventory_screen.dart';

enum RankBasis {
  mine('My score'),
  group('Group score');

  const RankBasis(this.label);
  final String label;
}

/// Ranks scored bottles within a category, optionally within a sub-style.
/// Number one holds the Crown Jewel (shared on a tie).
class RankingsTab extends StatefulWidget {
  const RankingsTab({super.key, required this.bottles, required this.user});
  final List<Bottle> bottles;
  final AppUser user;

  @override
  State<RankingsTab> createState() => _RankingsTabState();
}

class _RankingsTabState extends State<RankingsTab> {
  AlcoholType? _type;
  String? _subStyle;
  RankBasis _basis = RankBasis.group;

  ScoreSummary? _summary(Bottle b) =>
      _basis == RankBasis.mine ? b.myScore : b.headlineScore;

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final scored = widget.bottles.where((b) => _summary(b) != null).toList();
    final types = AlcoholType.values
        .where((t) => scored.any((b) => b.type == t))
        .toList();
    if (types.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Score a bottle and it will be ranked here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: skin.inkSoft),
          ),
        ),
      );
    }
    final type = types.contains(_type) ? _type! : types.first;
    final inType = scored.where((b) => b.type == type).toList();
    final styles = {
      for (final b in inType)
        if (b.subStyle.isNotEmpty) b.subStyle,
    }.toList();
    final style = styles.contains(_subStyle) ? _subStyle : null;
    final ranked = rank(
      inType.where((b) => style == null || b.subStyle == style),
      _summary,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<AlcoholType>(
                key: ValueKey(type),
                initialValue: type,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  isDense: true,
                ),
                items: [
                  for (final t in types)
                    DropdownMenuItem(value: t, child: Text(t.label)),
                ],
                onChanged: (t) => setState(() {
                  _type = t;
                  _subStyle = null;
                }),
              ),
            ),
            const SizedBox(width: 12),
            SegmentedButton<RankBasis>(
              showSelectedIcon: false,
              segments: [
                for (final r in RankBasis.values)
                  ButtonSegment(
                    value: r,
                    label: Text(r == RankBasis.mine ? 'Mine' : 'Group'),
                  ),
              ],
              selected: {_basis},
              onSelectionChanged: (s) => setState(() => _basis = s.first),
            ),
          ],
        ),
        if (styles.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: style == null,
                onSelected: (_) => setState(() => _subStyle = null),
              ),
              for (final s in styles)
                ChoiceChip(
                  label: Text(s),
                  selected: style == s,
                  onSelected: (_) => setState(() => _subStyle = s),
                ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        for (final r in ranked)
          Card(
            child: ListTile(
              leading: SizedBox(
                width: 36,
                child: r.crownJewel
                    ? Icon(
                        Icons.workspace_premium,
                        color: skin.gold,
                        size: 32,
                        semanticLabel: 'Crown Jewel',
                      )
                    : Center(
                        child: Text(
                          '#${r.rank}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
              ),
              title: Text(r.item.displayName),
              subtitle: Text(
                [
                  r.summary.tier.label,
                  'Liquid ${formatScore(r.summary.liquid)}',
                  if (r.item.subStyle.isNotEmpty) r.item.subStyle,
                  if (r.crownJewel) 'Crown Jewel',
                ].join(' · '),
              ),
              trailing: ScoreSeal(text: r.summary.totalLabel, size: 44),
              onTap: () => openBottle(context, widget.user, r.item.id),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          'Ties break on Liquid Score, then Palate, Balance, Finish, '
          'Complexity, Mouthfeel, Nose (provisional).',
          style: TextStyle(color: skin.inkSoft, fontSize: 12),
        ),
      ],
    );
  }
}
