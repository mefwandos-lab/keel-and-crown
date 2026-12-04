import 'package:material_ui/material_ui.dart';

import '../services/age_gate.dart';
import '../theme.dart';

class AgeGateScreen extends StatefulWidget {
  const AgeGateScreen({
    super.key,
    required this.onResult,
    this.blocked = false,
    this.today,
  });

  final ValueChanged<bool> onResult;
  final bool blocked;
  final DateTime? today;

  @override
  State<AgeGateScreen> createState() => _AgeGateScreenState();
}

class _AgeGateScreenState extends State<AgeGateScreen> {
  final _month = TextEditingController();
  final _day = TextEditingController();
  final _year = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _month.dispose();
    _day.dispose();
    _year.dispose();
    super.dispose();
  }

  void _submit() {
    final m = int.tryParse(_month.text);
    final d = int.tryParse(_day.text);
    final y = int.tryParse(_year.text);
    final today = widget.today ?? DateTime.now();
    if (m == null ||
        d == null ||
        y == null ||
        m < 1 ||
        m > 12 ||
        d < 1 ||
        d > 31 ||
        y < 1900 ||
        y > today.year) {
      setState(() => _error = 'Enter a valid date of birth.');
      return;
    }
    final dob = DateTime(y, m, d);
    if (dob.month != m) {
      setState(() => _error = 'Enter a valid date of birth.');
      return;
    }
    widget.onResult(isOfAge(dob, today));
  }

  Widget _field(TextEditingController c, String label, int length) => Expanded(
    flex: length,
    child: TextField(
      controller: c,
      keyboardType: TextInputType.number,
      maxLength: length,
      textAlign: TextAlign.center,
      decoration: InputDecoration(labelText: label, counterText: ''),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.liquor,
                    size: 56,
                    color: KcSkin.of(context).header,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Keel & Crown',
                    textAlign: TextAlign.center,
                    style: text.headlineMedium,
                  ),
                  const SizedBox(height: 24),
                  if (widget.blocked) ...[
                    Text(
                      'Sorry, you must be $legalDrinkingAge or older to use '
                      'Keel & Crown.',
                      textAlign: TextAlign.center,
                      style: text.titleMedium,
                    ),
                  ] else ...[
                    Text(
                      'This app is about alcohol. Please enter your date of '
                      'birth. You must be $legalDrinkingAge or older.',
                      textAlign: TextAlign.center,
                      style: text.bodyLarge,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _field(_month, 'MM', 2),
                        const SizedBox(width: 8),
                        _field(_day, 'DD', 2),
                        const SizedBox(width: 8),
                        _field(_year, 'YYYY', 4),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _submit,
                      child: const Text('Continue'),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Please drink responsibly.',
                      textAlign: TextAlign.center,
                      style: text.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
