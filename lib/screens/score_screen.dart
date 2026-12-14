import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/bottle.dart';
import '../models/scoring.dart';
import '../models/scoring_guidance.dart';
import '../models/scoring_levels.dart';
import '../services/app_services.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// The judge name to start with: the profile's, else the email's name part.
String defaultJudgeName(AppUser user, Map<String, dynamic> profile) {
  final n = '${profile['judgeName'] ?? ''}'.trim();
  if (n.isNotEmpty) return n;
  final local = user.email.split('@').first;
  return local.isEmpty
      ? 'Me'
      : '${local[0].toUpperCase()}${local.substring(1)}';
}

/// One judge scores one bottle. Any number of judges can score the same
/// bottle; the bottle's score averages each judge's latest entry.
class ScoreScreen extends StatefulWidget {
  const ScoreScreen({
    super.key,
    required this.user,
    required this.bottle,
    this.judge,
  });

  final AppUser user;
  final Bottle bottle;

  /// Rescore as this guest judge; null means the account holder ("Me").
  /// The judge's current entry pre-fills the form.
  final String? judge;

  @override
  State<ScoreScreen> createState() => _ScoreScreenState();
}

class _ScoreScreenState extends State<ScoreScreen> {
  final _judge = TextEditingController();
  final _notes = TextEditingController();
  final _discuss = TextEditingController();
  final Map<Criterion, int> _scores = {
    for (final c in Criterion.values) c: c.startValue,
  };
  bool _blind = false;
  bool _saving = false;
  bool _asOwner = true;
  String _me = 'Me';
  List<String> _guests = [];

  @override
  void initState() {
    super.initState();
    widget.judge == null ? _loadOwner() : _loadJudge(widget.judge!);
    _loadProfile();
  }

  void _prefill(ScoreEntry? cur) {
    for (final c in Criterion.values) {
      _scores[c] = cur?.score(c) ?? c.startValue;
    }
    _blind = cur?.blind ?? false;
  }

  void _loadOwner() {
    _asOwner = true;
    _prefill(
      currentEntries(widget.bottle.scores).where((e) => e.byOwner).firstOrNull,
    );
  }

  Future<void> _loadProfile() async {
    final profile = await context.read<AppServices>().bottles.profile(
      widget.user.uid,
    );
    if (!mounted) return;
    final saved = (profile['judges'] as List?)?.map((e) => '$e') ?? const [];
    setState(() {
      _me = defaultJudgeName(widget.user, profile);
      final seen = <String>{};
      _guests = [
        for (final j in [
          ...saved,
          ...widget.bottle.scores.where((e) => !e.byOwner).map((e) => e.judge),
        ])
          if (seen.add(j.toLowerCase())) j,
      ];
    });
  }

  void _loadJudge(String judge) {
    _asOwner = false;
    _judge.text = judge;
    _prefill(
      currentEntries(widget.bottle.scores)
          .where(
            (e) => !e.byOwner && e.judge.toLowerCase() == judge.toLowerCase(),
          )
          .firstOrNull,
    );
  }

  @override
  void dispose() {
    _judge.dispose();
    _notes.dispose();
    _discuss.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final ctrl = TextEditingController();
    final line = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Paste a score line'),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText:
                'New Score, not blind, Aberlour 18, Duane, '
                '4, 14, 18, 4, 14, 13, 14, 4, 3',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Fill in'),
          ),
        ],
      ),
    );
    if (line == null || !mounted) return;
    final parsed = parseScoreLine(line);
    final problems = parsed == null
        ? ['Could not read that line.']
        : ScoreEntry.validate(parsed.scores);
    if (problems.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(problems.join(' '))));
      return;
    }
    setState(() {
      _scores.addAll(parsed!.scores);
      _blind = parsed.blind;
      final isMe =
          parsed.judge.isEmpty ||
          parsed.judge.toLowerCase() == _me.toLowerCase();
      _asOwner = isMe;
      if (!isMe) _judge.text = parsed.judge;
    });
  }

  Future<void> _save() async {
    final judge = _asOwner ? _me : _judge.text.trim();
    if (judge.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter the judge\'s name.')));
      return;
    }
    final problems = ScoreEntry.validate(_scores);
    if (problems.isNotEmpty) return;
    final services = context.read<AppServices>();
    final entry = ScoreEntry(
      id: widget.bottle.nextScoreId,
      judge: judge,
      scores: Map.of(_scores),
      date: DateTime.now(),
      blind: _blind,
      notes: _notes.text.trim(),
      worthDiscussing: _discuss.text.trim(),
      byOwner: _asOwner,
    );

    // A duplicate-entry slip happened once: flag identical scores.
    final twin = currentEntries(widget.bottle.scores)
        .where(
          (e) =>
              (e.byOwner != entry.byOwner ||
                  e.judge.toLowerCase() != judge.toLowerCase()) &&
              e.sameScoresAs(entry),
        )
        .firstOrNull;
    if (twin != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Identical to another judge'),
          content: Text(
            'These nine scores match ${twin.judge}\'s exactly. '
            'Save anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Go back'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save anyway'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    setState(() => _saving = true);
    try {
      await services.saveBottle(
        widget.user.uid,
        widget.bottle.copyWith(
          scores: [...widget.bottle.scores, entry],
          updatedAt: DateTime.now(),
        ),
      );
      if (!_asOwner &&
          !_guests.any((j) => j.toLowerCase() == judge.toLowerCase())) {
        await services.bottles.updateProfile(widget.user.uid, {
          'judges': [..._guests, judge],
        });
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final text = Theme.of(context).textTheme;
    final entry = ScoreEntry(
      id: 0,
      judge: '',
      scores: _scores,
      date: DateTime.now(),
    );
    final guidance = spiritGuidance[widget.bottle.type];

    Widget stat(String label, String value) => Expanded(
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
          Text(value, style: text.titleMedium),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('SCORE IT'),
        actions: [
          IconButton(
            tooltip: 'Paste a score line',
            icon: const Icon(Icons.content_paste),
            onPressed: _paste,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          Row(
            children: [
              BottlePhoto(bottle: widget.bottle, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Text(widget.bottle.displayName, style: text.titleLarge),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Judge', style: text.titleMedium),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              ChoiceChip(
                key: const Key('judgeMe'),
                label: Text('Me ($_me)'),
                selected: _asOwner,
                onSelected: (_) => setState(_loadOwner),
              ),
              for (final j in _guests)
                ChoiceChip(
                  label: Text(j),
                  selected:
                      !_asOwner &&
                      _judge.text.trim().toLowerCase() == j.toLowerCase(),
                  onSelected: (_) => setState(() => _loadJudge(j)),
                ),
              ActionChip(
                key: const Key('addGuest'),
                avatar: const Icon(Icons.person_add, size: 18),
                label: const Text('Guest judge'),
                onPressed: () => setState(() {
                  _asOwner = false;
                  _judge.clear();
                  _prefill(null);
                }),
              ),
            ],
          ),
          if (!_asOwner) ...[
            const SizedBox(height: 8),
            TextField(
              key: const Key('judge'),
              controller: _judge,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Guest judge name',
                helperText:
                    'Scoring together on this phone. Everyone\'s '
                    'latest score is averaged into the group score.',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Blind tasting'),
            subtitle: const Text(
              'Score Look and Value after the reveal. Recorded only; '
              'it does not change the math.',
            ),
            value: _blind,
            onChanged: (v) => setState(() => _blind = v),
          ),
          for (final c in Criterion.values)
            _CriterionCard(
              criterion: c,
              value: _scores[c]!,
              levelNote: levelNote(
                widget.bottle.type,
                widget.bottle.subStyle,
                c,
                _scores[c]!,
              ),
              lookFor: guidance?.lookFor[c],
              subStyleNote:
                  guidance?.subStyleNotes[(widget.bottle.subStyle, c)],
              onChanged: (v) => setState(() => _scores[c] = v),
            ),
          if (guidance != null) ...[
            const SectionTitle('Common flaws'),
            Text(guidance.commonFlaws, style: TextStyle(color: skin.inkSoft)),
          ],
          const SectionTitle('Notes'),
          TextField(
            controller: _notes,
            maxLines: null,
            minLines: 2,
            decoration: const InputDecoration(hintText: 'Tasting notes'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _discuss,
            maxLines: null,
            decoration: const InputDecoration(
              labelText: 'Worth discussing',
              hintText: 'Where the judges split',
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  stat('LIQUID', '${entry.liquid} / 85'),
                  stat('VALUE', '${entry.value} / 10'),
                  Column(
                    children: [
                      ScoreSeal(
                        key: const Key('liveTotal'),
                        text: '${entry.total}',
                        caption: entry.tier.label.toUpperCase(),
                        size: 72,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('saveScore'),
            onPressed: _saving ? null : _save,
            child: const Text('SEAL YOUR SCORE'),
          ),
        ],
      ),
    );
  }
}

class _CriterionCard extends StatefulWidget {
  const _CriterionCard({
    required this.criterion,
    required this.value,
    required this.onChanged,
    this.levelNote,
    this.lookFor,
    this.subStyleNote,
  });

  final Criterion criterion;
  final int value;
  final ValueChanged<int> onChanged;

  /// What this score sounds like for this spirit; changes with [value].
  final String? levelNote;
  final String? lookFor;
  final String? subStyleNote;

  @override
  State<_CriterionCard> createState() => _CriterionCardState();
}

class _CriterionCardState extends State<_CriterionCard> {
  bool _showGuide = false;

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final c = widget.criterion;
    final value = widget.value;
    final onChanged = widget.onChanged;
    final lookFor = widget.lookFor;
    final subStyleNote = widget.subStyleNote;
    final anchor = c.anchorFor(value);
    return Card(
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    c.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: value > 0 ? () => onChanged(value - 1) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$value / ${c.max}',
                  key: Key('value-${c.name}'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: value < c.max ? () => onChanged(value + 1) : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            Slider(
              value: value.toDouble(),
              min: 0,
              max: c.max.toDouble(),
              divisions: c.max,
              label: '$value',
              onChanged: (v) => onChanged(v.round()),
            ),
            Text(
              '${anchor.label}: ${anchor.meaning}',
              key: Key('anchor-${c.name}'),
              style: TextStyle(color: skin.seal, fontWeight: FontWeight.w600),
            ),
            if (widget.levelNote != null) ...[
              const SizedBox(height: 4),
              Text(
                widget.levelNote!,
                key: Key('level-${c.name}'),
                style: TextStyle(color: skin.ink),
              ),
            ],
            if (lookFor != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => setState(() => _showGuide = !_showGuide),
                  child: Text(
                    _showGuide ? 'Hide what to look for' : 'What to look for',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            if (lookFor != null && _showGuide)
              Text(
                lookFor,
                style: TextStyle(color: skin.inkSoft, fontSize: 12),
              ),
            if (subStyleNote != null) ...[
              const SizedBox(height: 4),
              Text(
                subStyleNote,
                style: TextStyle(
                  color: skin.inkSoft,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}
