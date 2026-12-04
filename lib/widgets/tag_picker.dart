import 'package:material_ui/material_ui.dart';

/// Word-bank chips plus free custom tags (sections 5.3 and 5.4).
class TagPicker extends StatefulWidget {
  const TagPicker({
    super.key,
    required this.bank,
    required this.selected,
    required this.onChanged,
  });

  final List<String> bank;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  @override
  State<TagPicker> createState() => _TagPickerState();
}

class _TagPickerState extends State<TagPicker> {
  final _custom = TextEditingController();

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  void _toggle(String tag) {
    final next = [...widget.selected];
    final i = next.indexWhere((t) => t.toLowerCase() == tag.toLowerCase());
    i >= 0 ? next.removeAt(i) : next.add(tag);
    widget.onChanged(next);
  }

  void _addCustom() {
    final t = _custom.text.trim();
    if (t.isEmpty) return;
    if (!widget.selected.any((s) => s.toLowerCase() == t.toLowerCase())) {
      widget.onChanged([...widget.selected, t]);
    }
    _custom.clear();
  }

  @override
  Widget build(BuildContext context) {
    final lowerBank = widget.bank.map((e) => e.toLowerCase()).toSet();
    final custom = widget.selected
        .where((t) => !lowerBank.contains(t.toLowerCase()))
        .toList();
    final chosen = widget.selected.map((e) => e.toLowerCase()).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 0,
          children: [
            for (final t in [...widget.bank, ...custom])
              FilterChip(
                label: Text(t),
                visualDensity: VisualDensity.compact,
                selected: chosen.contains(t.toLowerCase()),
                onSelected: (_) => _toggle(t),
              ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _custom,
                decoration: const InputDecoration(
                  hintText: 'Add your own tag',
                  isDense: true,
                ),
                onSubmitted: (_) => _addCustom(),
              ),
            ),
            IconButton(onPressed: _addCustom, icon: const Icon(Icons.add)),
          ],
        ),
      ],
    );
  }
}
