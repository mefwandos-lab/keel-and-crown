import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/bottle.dart';
import '../models/scoring.dart';
import '../services/app_services.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Scores a bottle with [activeScoringSystem]. Everything on this screen is
/// driven by the system's criteria, so changing the scoring system needs no
/// UI work.
class ScoreScreen extends StatefulWidget {
  const ScoreScreen({
    super.key,
    required this.user,
    required this.bottle,
    this.system = activeScoringSystem,
  });

  final AppUser user;
  final Bottle bottle;
  final ScoringSystem system;

  @override
  State<ScoreScreen> createState() => _ScoreScreenState();
}

class _ScoreScreenState extends State<ScoreScreen> {
  late final Map<String, double> _values = {
    for (final c in widget.system.criteria)
      c.id:
          (widget.bottle.score?.systemId == widget.system.id
              ? widget.bottle.score!.values[c.id]
              : null) ??
          ((c.min + c.max) / 2 / c.step).round() * c.step,
  };
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final score = BottleScore.create(widget.system, _values);
    await context.read<AppServices>().bottles.save(
      widget.user.uid,
      widget.bottle.copyWith(score: () => score, updatedAt: DateTime.now()),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final total = widget.system.total(_values);
    return Scaffold(
      appBar: AppBar(title: const Text('SCORE IT')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          Row(
            children: [
              BottlePhoto(bottle: widget.bottle, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.bottle.displayName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ScoreSeal(
                key: const Key('liveTotal'),
                text: total.toStringAsFixed(widget.system.decimals),
                caption: 'OF ${widget.system.maxTotal.toStringAsFixed(0)}',
                size: 72,
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final c in widget.system.criteria)
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          c.label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Spacer(),
                        Text(
                          '${_values[c.id]!.toStringAsFixed(c.step < 1 ? 1 : 0)}'
                          ' / ${c.max.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    if (c.hint.isNotEmpty)
                      Text(
                        c.hint,
                        style: TextStyle(color: skin.inkSoft, fontSize: 12),
                      ),
                    Slider(
                      key: Key('slider-${c.id}'),
                      value: _values[c.id]!,
                      min: c.min,
                      max: c.max,
                      divisions: c.divisions,
                      onChanged: (v) => setState(() => _values[c.id] = v),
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
