import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/alcohol_type.dart';
import '../models/bottle.dart';
import '../models/scoring.dart';
import '../services/app_services.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'bottle_detail_screen.dart';
import 'bottle_form_screen.dart';
import 'import_scores_screen.dart';
import 'profile_screen.dart';
import 'rankings_screen.dart';

/// Signed-in shell: Cellar (home), Bottles, Profile. Cocktails, Locations
/// and DDD join the bar in Phase 2.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.user});
  final AppUser user;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  int _tab = 0;
  late final Stream<List<Bottle>> _bottles = context
      .read<AppServices>()
      .bottles
      .watch(widget.user.uid);

  void _add(List<Bottle> existing) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => BottleFormScreen(user: widget.user, existing: existing),
    ),
  );

  void _pour(List<Bottle> existing) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) =>
          BottleFormScreen(user: widget.user, existing: existing, asPour: true),
    ),
  );

  void _import(List<Bottle> existing) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ImportScoresScreen(user: widget.user, existing: existing),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Bottle>>(
      stream: _bottles,
      builder: (context, snap) {
        final bottles = snap.data ?? const <Bottle>[];
        final loading = !snap.hasData && !snap.hasError;
        final pages = [
          CellarTab(
            bottles: bottles,
            user: widget.user,
            onAdd: () => _add(bottles),
            onPour: () => _pour(bottles),
            onImport: () => _import(bottles),
            loading: loading,
          ),
          BottlesTab(
            bottles: bottles,
            user: widget.user,
            onAdd: () => _add(bottles),
            onPour: () => _pour(bottles),
            loading: loading,
          ),
          RankingsTab(bottles: bottles, user: widget.user),
          ProfileScreen(user: widget.user),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(
              const [
                'KEEL & CROWN',
                'BOTTLE COLLECTION',
                'RANKINGS',
                'PROFILE',
              ][_tab],
            ),
          ),
          body: snap.hasError
              ? Center(child: Text('Could not load bottles: ${snap.error}'))
              : pages[_tab],
          floatingActionButton: _tab >= 2
              ? null
              : FloatingActionButton.extended(
                  key: const Key('addBottle'),
                  onPressed: () => _add(bottles),
                  backgroundColor: KcSkin.of(context).header,
                  foregroundColor: KcSkin.of(context).gold,
                  icon: const Icon(Icons.add_a_photo),
                  label: const Text('Add bottle'),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'HOME'),
              NavigationDestination(icon: Icon(Icons.liquor), label: 'BOTTLES'),
              NavigationDestination(
                icon: Icon(Icons.workspace_premium),
                label: 'RANKINGS',
              ),
              NavigationDestination(icon: Icon(Icons.person), label: 'PROFILE'),
            ],
          ),
        );
      },
    );
  }
}

void openBottle(BuildContext context, AppUser user, String bottleId) =>
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BottleDetailScreen(user: user, bottleId: bottleId),
      ),
    );

class CellarTab extends StatelessWidget {
  const CellarTab({
    super.key,
    required this.bottles,
    required this.user,
    required this.onAdd,
    required this.onPour,
    required this.onImport,
    this.loading = false,
  });
  final List<Bottle> bottles;
  final AppUser user;
  final VoidCallback onAdd;
  final VoidCallback onPour;
  final VoidCallback onImport;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (bottles.isEmpty) {
      return EmptyCellar(onAdd: onAdd, onPour: onPour, onImport: onImport);
    }
    final skin = KcSkin.of(context);
    final cellar = bottles.where((b) => b.owned).toList();
    final pours = bottles.where((b) => b.isPour).toList()
      ..sort(
        (a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
      );
    final total = cellar.fold<int>(0, (s, b) => s + b.quantity);
    final value = cellar.fold<double>(
      0,
      (s, b) => s + (b.retailPrice ?? 0) * b.quantity,
    );
    final open = cellar.where((b) => b.fillStatus == FillStatus.opened).length;
    final recent = [...cellar]
      ..sort(
        (a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
      );
    final scored = rank(
      bottles,
      (b) => b.headlineScore,
    ).map((r) => r.item).toList();
    final unscored = cellar.where((b) => b.scores.isEmpty).length;

    Widget strip(List<Bottle> items) => SizedBox(
      height: 120,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final b in items.take(10))
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                onTap: () => openBottle(context, user, b.id),
                child: SizedBox(
                  width: 84,
                  child: Column(
                    children: [
                      BottlePhoto(bottle: b, size: 76),
                      const SizedBox(height: 4),
                      Text(
                        b.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    Widget stat(String label, String v) => Expanded(
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 0.8,
              color: skin.inkSoft,
            ),
          ),
          const SizedBox(height: 4),
          Text(v, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        ScoreActions(onPour: onPour, onImport: onImport),
        const SectionTitle('My Cellar'),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Row(
              children: [
                stat('TOTAL BOTTLES', '$total'),
                stat('COLLECTION VALUE', '\$${value.toStringAsFixed(0)}'),
                stat('OPEN BOTTLES', '$open'),
              ],
            ),
          ),
        ),
        if (recent.isNotEmpty) ...[
          const SectionTitle('Recently Added'),
          strip(recent),
        ],
        if (pours.isNotEmpty) ...[
          SectionTitle('Recent Pours (${pours.length})'),
          strip(pours),
        ],
        const SectionTitle('Top Scored'),
        if (scored.isEmpty)
          Text(
            'Score a bottle to see your favorites here.',
            style: TextStyle(color: skin.inkSoft),
          )
        else
          for (final b in scored.take(5))
            Card(
              child: ListTile(
                leading: BottlePhoto(bottle: b, size: 44),
                title: Text(b.displayName),
                subtitle: Text(b.type.label),
                trailing: ScoreSeal(
                  text: b.headlineScore!.totalLabel,
                  size: 44,
                ),
                onTap: () => openBottle(context, user, b.id),
              ),
            ),
        if (unscored > 0) ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.edit_note, color: skin.seal),
              title: Text(
                '$unscored bottle${unscored == 1 ? '' : 's'} '
                'not scored yet',
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Score a pour / import scores, at the top of the home page.
class ScoreActions extends StatelessWidget {
  const ScoreActions({super.key, required this.onPour, required this.onImport});
  final VoidCallback onPour;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            key: const Key('scorePour'),
            onPressed: onPour,
            icon: const Icon(Icons.local_bar),
            label: const Text('Score a pour'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('importScores'),
            onPressed: onImport,
            icon: const Icon(Icons.content_paste),
            label: const Text('Paste scores'),
          ),
        ),
      ],
    ),
  );
}

class EmptyCellar extends StatelessWidget {
  const EmptyCellar({
    super.key,
    required this.onAdd,
    this.onPour,
    this.onImport,
  });
  final VoidCallback onAdd;
  final VoidCallback? onPour;
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.liquor, size: 72, color: skin.border),
            const SizedBox(height: 16),
            Text(
              'Your cellar is empty',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Snap a photo of a bottle or type it in to start your '
              'collection.',
              textAlign: TextAlign.center,
              style: TextStyle(color: skin.inkSoft),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Add your first bottle'),
            ),
            if (onPour != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onPour,
                icon: const Icon(Icons.local_bar),
                label: const Text('Score a pour instead'),
              ),
            ],
            if (onImport != null)
              TextButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.content_paste),
                label: const Text('Paste scores from a spreadsheet'),
              ),
          ],
        ),
      ),
    );
  }
}

enum BottleSort {
  recent('Recently added'),
  score('Score'),
  name('Name'),
  value('Value');

  const BottleSort(this.label);
  final String label;
}

/// Filters and sorts the collection (kept pure for testing).
List<Bottle> filterBottles(
  List<Bottle> all, {
  String query = '',
  Role? role,
  BottleSort sort = BottleSort.recent,
}) {
  final q = query.trim().toLowerCase();
  final out = all.where((b) {
    if (role != null && b.role != role) return false;
    if (q.isEmpty) return true;
    return b.displayName.toLowerCase().contains(q) ||
        b.type.label.toLowerCase().contains(q);
  }).toList();
  switch (sort) {
    case BottleSort.recent:
      out.sort(
        (a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
      );
    case BottleSort.score:
      out.sort(
        (a, b) => (b.headlineScore?.total ?? -1).compareTo(
          a.headlineScore?.total ?? -1,
        ),
      );
    case BottleSort.name:
      out.sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
    case BottleSort.value:
      out.sort((a, b) => (b.retailPrice ?? 0).compareTo(a.retailPrice ?? 0));
  }
  return out;
}

class BottlesTab extends StatefulWidget {
  const BottlesTab({
    super.key,
    required this.bottles,
    required this.user,
    required this.onAdd,
    required this.onPour,
    this.loading = false,
  });
  final List<Bottle> bottles;
  final AppUser user;
  final VoidCallback onAdd;
  final VoidCallback onPour;
  final bool loading;

  @override
  State<BottlesTab> createState() => _BottlesTabState();
}

class _BottlesTabState extends State<BottlesTab> {
  String _query = '';
  Role? _role;
  BottleSort _sort = BottleSort.recent;
  bool _pours = false;

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.bottles.isEmpty) {
      return EmptyCellar(onAdd: widget.onAdd, onPour: widget.onPour);
    }
    final skin = KcSkin.of(context);
    final shown = filterBottles(
      widget.bottles.where((b) => b.isPour == _pours).toList(),
      query: _query,
      role: _role,
      sort: _sort,
    );
    final pourCount = widget.bottles.where((b) => b.isPour).length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: Text('Cellar (${widget.bottles.length - pourCount})'),
              ),
              ButtonSegment(value: true, label: Text('Pours ($pourCount)')),
            ],
            selected: {_pours},
            onSelectionChanged: (v) => setState(() => _pours = v.first),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final r in [null, ...Role.values])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(r?.label ?? 'All'),
                    selected: _role == r,
                    onSelected: (_) => setState(() => _role = r),
                  ),
                ),
              PopupMenuButton<BottleSort>(
                initialValue: _sort,
                onSelected: (s) => setState(() => _sort = s),
                itemBuilder: (_) => [
                  for (final s in BottleSort.values)
                    PopupMenuItem(value: s, child: Text(s.label)),
                ],
                child: Chip(
                  avatar: const Icon(Icons.sort, size: 18),
                  label: Text('Sort: ${_sort.label}'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Text(
                    _pours
                        ? 'No pours yet. Tap Score a pour on the home page.'
                        : 'No bottles match.',
                    style: TextStyle(color: skin.inkSoft),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.7,
                  ),
                  itemCount: shown.length,
                  itemBuilder: (_, i) => BottleCard(
                    bottle: shown[i],
                    onTap: () => openBottle(context, widget.user, shown[i].id),
                  ),
                ),
        ),
      ],
    );
  }
}

class BottleCard extends StatelessWidget {
  const BottleCard({super.key, required this.bottle, required this.onTap});
  final Bottle bottle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final b = bottle;
    final fill = b.isPour
        ? (b.whereTasted.isEmpty ? 'Pour' : 'Pour · ${b.whereTasted}')
        : switch (b.fillStatus) {
            FillStatus.opened => '${b.fillPercent ?? '?'}% full',
            _ => b.fillStatus.label,
          };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (_, c) => Center(
                          child: BottlePhoto(
                            bottle: b,
                            size: c.biggest.shortestSide,
                          ),
                        ),
                      ),
                    ),
                    if (b.headlineScore != null)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: ScoreSeal(
                          text: b.headlineScore!.totalLabel,
                          size: 40,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                b.displayName.toUpperCase(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Cinzel',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              Text(
                [
                  b.type.label,
                  if (b.volumeMl != null) '${b.volumeMl}ml',
                  if (b.quantity > 1) '×${b.quantity}',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: skin.inkSoft),
              ),
              Text(
                fill,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: skin.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
