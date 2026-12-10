import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/alcohol_type.dart';
import '../models/bottle.dart';
import '../models/scoring.dart';
import '../services/app_services.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'score_screen.dart';

/// One pasted line, ready to save.
class ImportRow {
  ImportRow(this.line, this.parsed, this.problems)
    : brand = parsed?.bottleName ?? '';

  final String line;
  final ParsedScoreLine? parsed;
  final List<String> problems;

  String brand;
  String ageStatement = '';
  AlcoholType type = AlcoholType.whiskey;
  String subStyle = '';

  /// False until the AI (or the user) has set the type.
  bool typed = false;

  bool get ok => parsed != null && problems.isEmpty;

  int get total => ScoreEntry(
    id: 0,
    judge: '',
    scores: parsed!.scores,
    date: DateTime(2000),
  ).total;

  Bottle get probe =>
      Bottle(id: '', brand: brand, ageStatement: ageStatement, type: type);
}

/// Parses pasted text: one score per line, in the score-line format.
/// Lines that are blank or have no numbers (a header row) are skipped.
List<ImportRow> parseImport(String text) {
  final rows = <ImportRow>[];
  for (final raw in text.split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty || !RegExp(r'\d').hasMatch(line)) continue;
    final p = parseScoreLine(line);
    rows.add(
      ImportRow(
        line,
        p,
        p == null
            ? ['Could not read this line.']
            : ScoreEntry.validate(p.scores),
      ),
    );
  }
  return rows;
}

/// What saving an import does: which rows add a score to something that
/// already exists, and which create a new pour. Kept pure for testing.
/// Rows for the same drink share one pour, so two judges' scores land on
/// the same entry.
List<Bottle> applyImport({
  required List<ImportRow> rows,
  required List<Bottle> existing,
  required String myName,
  required String where,
  required DateTime date,
  required String Function() newId,
}) {
  final changed = <String, Bottle>{};
  Bottle? find(String key) {
    for (final b in changed.values) {
      if (b.productKey == key) return b;
    }
    for (final b in existing) {
      if (b.productKey == key) return b;
    }
    return null;
  }

  for (final r in rows.where((r) => r.ok)) {
    final p = r.parsed!;
    final probe = r.probe;
    final base =
        find(probe.productKey) ??
        Bottle(
          id: newId(),
          brand: r.brand.trim(),
          ageStatement: r.ageStatement.trim(),
          type: r.type,
          subStyle: r.subStyle,
          owned: false,
          whereTasted: where.trim(),
          createdAt: date,
        );
    final isMe =
        p.judge.isEmpty || p.judge.toLowerCase() == myName.toLowerCase();
    final entry = ScoreEntry(
      id: base.nextScoreId,
      judge: isMe ? myName : p.judge,
      scores: p.scores,
      date: date,
      blind: p.blind,
      byOwner: isMe,
    );
    changed[base.id] = base.copyWith(
      scores: [...base.scores, entry],
      subStyle: base.subStyle.isEmpty ? r.subStyle : null,
      updatedAt: DateTime.now(),
    );
  }
  return changed.values.toList();
}

/// Paste many score lines at once (a cruise, a tasting night) and save
/// them as pours, without adding bottles to the cellar.
class ImportScoresScreen extends StatefulWidget {
  const ImportScoresScreen({
    super.key,
    required this.user,
    required this.existing,
  });
  final AppUser user;
  final List<Bottle> existing;

  @override
  State<ImportScoresScreen> createState() => _ImportScoresScreenState();
}

class _ImportScoresScreenState extends State<ImportScoresScreen> {
  final _text = TextEditingController();
  final _where = TextEditingController();
  DateTime _date = DateTime.now();
  List<ImportRow>? _rows;
  bool _sorting = false;
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    _where.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    FocusScope.of(context).unfocus();
    final rows = parseImport(_text.text);
    setState(() => _rows = rows);
    final good = rows.where((r) => r.ok).toList();
    if (good.isEmpty) return;
    setState(() => _sorting = true);
    try {
      final guesses = await context.read<AppServices>().labels.classify([
        for (final r in good) r.brand,
      ]);
      if (!mounted) return;
      setState(() {
        for (var i = 0; i < good.length && i < guesses.length; i++) {
          final g = guesses[i];
          if (g == null) continue;
          final r = good[i];
          if (g.type != null) {
            r.type = g.type!;
            r.typed = true;
          }
          r.subStyle = g.subStyle ?? '';
          if (g.brand != null) r.brand = g.brand!;
          r.ageStatement = g.ageStatement ?? '';
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Couldn't sort them automatically. Set each type below.",
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sorting = false);
    }
  }

  Future<void> _save() async {
    final rows = _rows!;
    final services = context.read<AppServices>();
    final uid = widget.user.uid;
    setState(() => _saving = true);
    try {
      final profile = await services.bottles.profile(uid);
      final me = defaultJudgeName(widget.user, profile);
      final changed = applyImport(
        rows: rows,
        existing: widget.existing,
        myName: me,
        where: _where.text,
        date: _date,
        newId: services.bottles.newId,
      );
      for (final b in changed) {
        await services.saveBottle(uid, b);
      }
      final guests = {
        for (final r in rows.where((r) => r.ok))
          if (r.parsed!.judge.isNotEmpty &&
              r.parsed!.judge.toLowerCase() != me.toLowerCase())
            r.parsed!.judge,
      };
      final saved = (profile['judges'] as List?)?.map((e) => '$e') ?? [];
      final newGuests = guests.where(
        (g) => !saved.any((s) => s.toLowerCase() == g.toLowerCase()),
      );
      if (newGuests.isNotEmpty) {
        await services.bottles.updateProfile(uid, {
          'judges': [...saved, ...newGuests],
        });
      }
      if (!mounted) return;
      final n = rows.where((r) => r.ok).length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved $n score${n == 1 ? '' : 's'}.')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  Widget _rowCard(ImportRow r) {
    final skin = KcSkin.of(context);
    if (!r.ok) {
      return Card(
        child: ListTile(
          leading: Icon(Icons.error_outline, color: skin.seal),
          title: Text(r.line, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text(r.problems.join(' ')),
        ),
      );
    }
    final p = r.parsed!;
    final summary = ScoreSummary.of([
      ScoreEntry(id: 0, judge: '', scores: p.scores, date: DateTime(2000)),
    ])!;
    final match = [...widget.existing]
        .where((b) => b.productKey == r.probe.productKey)
        .firstOrNull;
    final styles = subStyles[r.type];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.ageStatement.isEmpty
                            ? r.brand
                            : '${r.brand} ${r.ageStatement}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        [
                          p.judge.isEmpty ? 'Me' : p.judge,
                          if (p.blind) 'blind',
                          if (match != null)
                            match.owned
                                ? 'adds to your cellar bottle'
                                : 'adds to your pour',
                        ].join(' · '),
                        style: TextStyle(fontSize: 12, color: skin.inkSoft),
                      ),
                    ],
                  ),
                ),
                ScoreSeal(
                  text: summary.totalLabel,
                  caption: summary.tier.label.toUpperCase(),
                  size: 48,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<AlcoholType>(
                    key: ValueKey('type-${r.line}-${r.type.name}'),
                    initialValue: r.type,
                    isDense: true,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Type',
                      helperText: r.typed ? null : 'Check this',
                    ),
                    items: [
                      for (final t in AlcoholType.values)
                        DropdownMenuItem(value: t, child: Text(t.label)),
                    ],
                    onChanged: (t) => setState(() {
                      r.type = t ?? r.type;
                      r.typed = true;
                      r.subStyle = '';
                    }),
                  ),
                ),
                if (styles != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('style-${r.line}-${r.type.name}'),
                      initialValue: styles.contains(r.subStyle)
                          ? r.subStyle
                          : null,
                      isDense: true,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Sub-style'),
                      items: [
                        for (final o in styles)
                          DropdownMenuItem(value: o, child: Text(o)),
                      ],
                      onChanged: (v) => setState(() => r.subStyle = v ?? ''),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final rows = _rows;
    final good = rows?.where((r) => r.ok).length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('PASTE SCORES')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          if (rows == null) ...[
            Text(
              'Paste one score per line, in your score-line format or '
              'copied straight from a spreadsheet:',
              style: TextStyle(color: skin.inkSoft),
            ),
            const SizedBox(height: 6),
            Text(
              'New Score, not blind, Aberlour 18, Duane, '
              '4, 14, 18, 4, 14, 13, 14, 4, 3',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
            const SizedBox(height: 6),
            Text(
              '"New Score", blind and judge are optional. No judge means '
              'you. They are saved as pours, not cellar bottles. If you '
              'already have one, the score is added to it.',
              style: TextStyle(color: skin.inkSoft, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('importText'),
              controller: _text,
              minLines: 8,
              maxLines: 20,
              decoration: const InputDecoration(
                hintText: 'Paste here',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('importRead'),
              onPressed: _read,
              icon: const Icon(Icons.playlist_add_check),
              label: const Text('READ THEM'),
            ),
          ] else ...[
            TextField(
              key: const Key('importWhere'),
              controller: _where,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Where you had them',
                hintText: 'e.g. Caribbean cruise',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(1990),
                  lastDate: DateTime.now(),
                );
                if (d != null) setState(() => _date = d);
              },
              icon: const Icon(Icons.event),
              label: Text('Tasted ${shortDate(_date)}'),
            ),
            const SizedBox(height: 8),
            if (_sorting)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('Sorting them into types...'),
                  ],
                ),
              )
            else
              Text(
                '$good of ${rows.length} line${rows.length == 1 ? '' : 's'} '
                'ready. Check the types, then save.',
                style: TextStyle(color: skin.inkSoft),
              ),
            for (final r in rows) _rowCard(r),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() => _rows = null),
                  child: const Text('Back'),
                ),
                const Spacer(),
                FilledButton(
                  key: const Key('importSave'),
                  onPressed: _saving || _sorting || good == 0 ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text('SAVE $good SCORE${good == 1 ? '' : 'S'}'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
