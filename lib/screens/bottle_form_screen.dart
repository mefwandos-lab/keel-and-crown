import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/alcohol_type.dart';
import '../models/bottle.dart';
import '../models/scoring.dart';
import '../models/scoring_levels.dart';
import '../services/app_services.dart';
import '../services/auth_service.dart';
import '../services/label_reader.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/tag_picker.dart';
import 'score_screen.dart';

enum DuplicateChoice { updateExisting, addNew }

/// Add a bottle (photo or manual) or edit one.
class BottleFormScreen extends StatefulWidget {
  const BottleFormScreen({
    super.key,
    required this.user,
    this.bottle,
    this.existing = const [],
    this.prefill,
    this.asPour = false,
    this.toCellar = false,
  });

  /// Start a new pour (tasted, not owned) instead of a cellar bottle.
  final bool asPour;

  /// Editing a pour to move it into the cellar ("I bought this").
  final bool toCellar;

  /// Starting values for a new bottle (Duplicate action).
  final Bottle? prefill;

  final AppUser user;

  /// The bottle being edited; null when adding.
  final Bottle? bottle;

  /// The current collection, for duplicate checks and inventory numbers.
  final List<Bottle> existing;

  @override
  State<BottleFormScreen> createState() => _BottleFormScreenState();
}

class _BottleFormScreenState extends State<BottleFormScreen> {
  final _form = GlobalKey<FormState>();
  late Bottle _b;
  Uint8List? _newPhoto;
  bool _saving = false;
  bool _reading = false;

  /// Price boxes filled by the AI and not yet touched by hand.
  bool _retailEstimated = false;
  bool _secondaryEstimated = false;

  late final _brand = TextEditingController(text: _b.brand);
  late final _age = TextEditingController(text: _b.ageStatement);
  late final _volume = TextEditingController(
    text: _b.volumeMl?.toString() ?? '',
  );
  late final _abv = TextEditingController(text: _num(_b.abv));
  late final _price = TextEditingController(text: _num(_b.retailPrice));
  late final _secondary = TextEditingController(text: _num(_b.secondaryPrice));
  late final _paid = TextEditingController(text: _num(_b.pricePaid));
  late final _where = TextEditingController(text: _b.whereBought);
  late final _tasted = TextEditingController(text: _b.whereTasted);
  late final _nose = TextEditingController(text: _b.nose);
  late final _palate = TextEditingController(text: _b.palate);
  late final _finish = TextEditingController(text: _b.finish);
  late final _notes = TextEditingController(text: _b.notes);
  late final Map<String, TextEditingController> _prod = {};

  bool get _editing => widget.bottle != null;

  static String _num(double? v) =>
      v == null ? '' : (v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v');

  @override
  void initState() {
    super.initState();
    _b =
        widget.bottle ??
        widget.prefill ??
        Bottle(
          id: context.read<AppServices>().bottles.newId(),
          brand: '',
          type: AlcoholType.whiskey,
          volumeMl: widget.asPour ? null : 750,
          dateAcquired: widget.asPour ? null : DateTime.now(),
          owned: !widget.asPour,
        );
    if (widget.toCellar) {
      _b = _b.copyWith(
        owned: true,
        volumeMl: () => _b.volumeMl ?? 750,
        dateAcquired: () => DateTime.now(),
      );
    }
  }

  bool get _pour => _b.isPour;

  @override
  void dispose() {
    for (final c in [
      _brand,
      _age,
      _volume,
      _abv,
      _price,
      _secondary,
      _paid,
      _where,
      _tasted,
      _nose,
      _palate,
      _finish,
      _notes,
      ..._prod.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _prodCtrl(String field) =>
      _prod[field] ??= TextEditingController(text: _b.production[field] ?? '');

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 75,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() => _newPhoto = bytes);
      // New bottles: read the label straight away. Edits use the button.
      if (!_editing) await _readLabel();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not get photo: $e')));
    }
  }

  /// Sends the photo to the AI and fills in what it read. On a blank new
  /// bottle everything it found is used; otherwise only empty fields are
  /// filled, so nothing typed by hand is overwritten.
  Future<void> _readLabel() async {
    final photo = _newPhoto;
    if (photo == null || _reading) return;
    final services = context.read<AppServices>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _reading = true);
    try {
      final guess = await services.labels.read(photo);
      if (!mounted) return;
      if (guess == null) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text("Couldn't read the label. Fill it in by hand."),
          ),
        );
        return;
      }
      setState(() => _applyGuess(guess));
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Filled in from the label. Give it a quick check. '
            'Prices are AI estimates, not live market prices.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      // Alpha builds show the reason so problems can be diagnosed from a
      // screenshot.
      final reason = '$e';
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 10),
          content: Text(
            "Label reading isn't available right now. Fill it in by hand.\n"
            '${reason.length > 300 ? reason.substring(0, 300) : reason}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  void _applyGuess(LabelGuess g) {
    final fresh = !_editing && _brand.text.trim().isEmpty;
    void fill(TextEditingController c, String? v) {
      if (v != null && (fresh || c.text.trim().isEmpty)) c.text = v;
    }

    fill(_brand, g.brand);
    fill(_age, g.ageStatement);
    fill(_abv, g.abv == null ? null : _num(g.abv));
    if (g.retailPrice != null && (fresh || _price.text.trim().isEmpty)) {
      _price.text = _num(g.retailPrice!.roundToDouble());
      _retailEstimated = true;
    }
    if (g.secondaryPrice != null && (fresh || _secondary.text.trim().isEmpty)) {
      _secondary.text = _num(g.secondaryPrice!.roundToDouble());
      _secondaryEstimated = true;
    }
    if (g.volumeMl != null && (fresh || _volume.text.trim().isEmpty)) {
      _volume.text = '${g.volumeMl}';
    }
    if (g.type != null && (fresh || g.type == _b.type)) {
      final typeChanged = g.type != _b.type;
      if (typeChanged) {
        for (final c in _prod.values) {
          c.dispose();
        }
        _prod.clear();
      }
      final production = typeChanged ? <String, String>{} : {..._b.production};
      for (final e in g.production.entries) {
        final current = production[e.key] ?? _prod[e.key]?.text.trim() ?? '';
        if (!fresh && current.isNotEmpty) continue;
        production[e.key] = e.value;
        _prod[e.key]?.text = e.value;
      }
      _b = _b.copyWith(
        type: g.type,
        production: production,
        subStyle: g.subStyle != null && (fresh || _b.subStyle.isEmpty)
            ? g.subStyle
            : (typeChanged ? '' : _b.subStyle),
      );
    }
  }

  double? _parse(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(RegExp(r'[\$,%]'), ''));

  Bottle _collect() {
    final production = <String, String>{};
    for (final field in (productionTerms[_b.type] ?? {}).keys) {
      final v = _b.production[field] ?? _prod[field]?.text.trim() ?? '';
      if (v.isNotEmpty) production[field] = v;
    }
    final isSpirit = _b.role.usesTastingNotes;
    return _b.copyWith(
      brand: _brand.text.trim(),
      ageStatement: _age.text.trim(),
      volumeMl: () => int.tryParse(_volume.text.trim()),
      abv: () => _parse(_abv),
      retailPrice: () => _parse(_price),
      secondaryPrice: () => _parse(_secondary),
      pricePaid: () => _parse(_paid),
      whereBought: _where.text.trim(),
      whereTasted: _tasted.text.trim(),
      nose: isSpirit ? _nose.text.trim() : '',
      palate: isSpirit ? _palate.text.trim() : '',
      finish: isSpirit ? _finish.text.trim() : '',
      tastingTags: isSpirit ? _b.tastingTags : const [],
      sweetness: () => isSpirit ? null : _b.sweetness,
      body: () => isSpirit ? null : _b.body,
      flavorTags: isSpirit ? const [] : _b.flavorTags,
      production: production,
      notes: _notes.text.trim(),
      updatedAt: DateTime.now(),
    );
  }

  Future<DuplicateChoice?> _askDuplicate(Bottle dup) =>
      showDialog<DuplicateChoice>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Duplicate bottle found'),
          content: Text(
            '${dup.displayName} is already in your collection '
            '(quantity ${dup.quantity}). Is this another bottle of the '
            'same thing, or one you want to track separately?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, DuplicateChoice.addNew),
              child: const Text('Add as new'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, DuplicateChoice.updateExisting),
              child: const Text('Add 1 to existing'),
            ),
          ],
        ),
      );

  Future<bool?> _askScoreExisting(Bottle same) => showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Already in your app'),
      content: Text(
        '${same.displayName} is already '
        '${same.owned ? 'in your cellar' : 'in your pours'}. '
        'Add this score to it, or keep a separate pour?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Separate pour'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Score that one'),
        ),
      ],
    ),
  );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final services = context.read<AppServices>();
    final uid = widget.user.uid;
    var bottle = _collect();

    if (!_editing && _pour) {
      // Already scored or owned: add the score to that one instead.
      final same = widget.existing
          .where((b) => b.productKey == bottle.productKey)
          .firstOrNull;
      if (same != null) {
        final useIt = await _askScoreExisting(same);
        if (useIt == null || !mounted) return;
        if (useIt) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => ScoreScreen(user: widget.user, bottle: same),
            ),
          );
          return;
        }
      }
    }

    if (!_editing && !_pour) {
      final dup = findDuplicate(widget.existing.where((b) => b.owned), bottle);
      if (dup != null) {
        final choice = await _askDuplicate(dup);
        if (choice == null || !mounted) return;
        if (choice == DuplicateChoice.updateExisting) {
          await services.saveBottle(
            uid,
            dup.copyWith(quantity: dup.quantity + 1, updatedAt: DateTime.now()),
          );
          if (mounted) Navigator.of(context).pop();
          return;
        }
      }
    }

    setState(() => _saving = true);
    try {
      if (!_editing) {
        bottle = bottle.copyWith(
          inventoryNumber: bottle.owned
              ? nextInventoryNumber(widget.existing, bottle.type)
              : 0,
          createdAt: DateTime.now(),
        );
      } else if (bottle.owned &&
          (bottle.type != widget.bottle!.type || widget.bottle!.isPour)) {
        // Inventory numbers are scoped within type.
        bottle = bottle.copyWith(
          inventoryNumber: nextInventoryNumber(
            widget.existing.where((b) => b.id != bottle.id),
            bottle.type,
          ),
        );
      }
      if (_newPhoto != null) {
        final old = bottle.photoPath;
        final stored = await services.photos.upload(uid, bottle.id, _newPhoto!);
        bottle = bottle.copyWith(
          photoUrl: () => stored.url,
          photoPath: () => stored.path,
        );
        if (old != null) await services.photos.delete(old);
      }
      await services.saveBottle(uid, bottle, before: widget.bottle);
      if (!mounted) return;
      if (_pour && !_editing) {
        // A pour is entered to be scored: go straight to scoring.
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ScoreScreen(user: widget.user, bottle: bottle),
          ),
        );
      } else {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickDate(
    DateTime? current,
    ValueChanged<DateTime?> onPicked,
  ) async {
    final d = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (d != null) onPicked(d);
  }

  Widget _photoSection(KcSkin skin) {
    Widget preview;
    if (_newPhoto != null) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(_newPhoto!, height: 200, fit: BoxFit.cover),
      );
    } else if (_b.photoUrl != null) {
      preview = BottlePhoto(bottle: _b, size: 200);
    } else {
      preview = Container(
        height: 160,
        decoration: BoxDecoration(
          color: skin.parchmentDeep,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: skin.border),
        ),
        alignment: Alignment.center,
        child: Icon(Icons.photo_camera, size: 56, color: skin.border),
      );
    }
    return Column(
      children: [
        Center(child: preview),
        if (_reading)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text('Reading the label...'),
              ],
            ),
          )
        else if (_newPhoto != null)
          TextButton.icon(
            key: const Key('readLabel'),
            onPressed: _readLabel,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Fill in from label'),
          ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pickPhoto(ImageSource.camera),
              icon: const Icon(Icons.photo_camera),
              label: const Text('Take photo'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _pickPhoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: const Text('Library'),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final abv = _parse(_abv);
    final terms = productionTerms[_b.type] ?? const {};
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.toCellar
              ? 'ADD TO CELLAR'
              : _pour
              ? (_editing ? 'EDIT POUR' : 'SCORE A POUR')
              : (_editing ? 'EDIT BOTTLE' : 'ADD NEW BOTTLE'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            _photoSection(skin),
            const SectionTitle('The bottle'),
            TextFormField(
              key: const Key('brand'),
              controller: _brand,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Brand / name *',
                hintText: 'e.g. Woodford Reserve Double Oaked',
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter the brand.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _age,
              decoration: const InputDecoration(
                labelText: 'Age statement',
                hintText: 'e.g. 12 Year',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<AlcoholType>(
              key: ValueKey('type-${_b.type.name}'),
              initialValue: _b.type,
              decoration: InputDecoration(
                labelText: 'Type',
                helperText: 'Role: ${_b.role.label}',
              ),
              items: [
                for (final t in AlcoholType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (t) => setState(
                () => _b = _b.copyWith(
                  type: t,
                  production: const {},
                  subStyle: '',
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (!_pour)
              Wrap(
                spacing: 6,
                children: [
                  for (final v in standardVolumesMl)
                    ChoiceChip(
                      label: Text(v >= 1000 ? '${v / 1000}L' : '${v}ml'),
                      selected: _volume.text == '$v',
                      onSelected: (_) => setState(() => _volume.text = '$v'),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (!_pour) ...[
                  Expanded(
                    child: TextFormField(
                      controller: _volume,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Volume',
                        suffixText: 'ml',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: TextFormField(
                    controller: _abv,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'ABV',
                      suffixText: '%',
                      helperText: abv == null
                          ? null
                          : '${(abv * 2).toStringAsFixed(1)} proof',
                    ),
                    validator: (v) {
                      if ((v ?? '').trim().isEmpty) return null;
                      final n = _parse(_abv);
                      return n == null || n <= 0 || n > 100
                          ? 'ABV is 0–100%'
                          : null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Retail price',
                      prefixText: '\$',
                      helperText: _retailEstimated ? 'AI estimate' : null,
                    ),
                    onChanged: (_) {
                      if (_retailEstimated) {
                        setState(() => _retailEstimated = false);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _secondary,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Secondary price',
                      prefixText: '\$',
                      helperText: _secondaryEstimated ? 'AI estimate' : null,
                    ),
                    onChanged: (_) {
                      if (_secondaryEstimated) {
                        setState(() => _secondaryEstimated = false);
                      }
                    },
                  ),
                ),
              ],
            ),
            if (terms.isNotEmpty || subStyles.containsKey(_b.type)) ...[
              SectionTitle('${_b.type.label} details'),
              if (subStyles[_b.type] case final styles?) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey('substyle-${_b.type.name}-${_b.subStyle}'),
                  initialValue: styles.contains(_b.subStyle)
                      ? _b.subStyle
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Sub-style',
                    helperText: 'Bottles are ranked within their sub-style',
                  ),
                  items: [
                    for (final o in styles)
                      DropdownMenuItem(value: o, child: Text(o)),
                  ],
                  onChanged: (v) =>
                      setState(() => _b = _b.copyWith(subStyle: v ?? '')),
                ),
                const SizedBox(height: 12),
              ],
              for (final e in terms.entries) ...[
                if (e.value.isEmpty)
                  TextFormField(
                    key: ValueKey('prod-${_b.type.name}-${e.key}'),
                    controller: _prodCtrl(e.key),
                    decoration: InputDecoration(labelText: e.key),
                  )
                else
                  DropdownButtonFormField<String>(
                    key: ValueKey(
                      'prod-${_b.type.name}-${e.key}-${_b.production[e.key]}',
                    ),
                    initialValue: e.value.contains(_b.production[e.key])
                        ? _b.production[e.key]
                        : null,
                    decoration: InputDecoration(labelText: e.key),
                    items: [
                      for (final o in e.value)
                        DropdownMenuItem(value: o, child: Text(o)),
                    ],
                    onChanged: (v) => setState(
                      () => _b = _b.copyWith(
                        production: {..._b.production, e.key: v ?? ''},
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
            ],
            if (_pour) ...[
              const SectionTitle('Where you had it'),
              TextFormField(
                key: const Key('whereTasted'),
                controller: _tasted,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: "e.g. Jack's Bar, Mike's house, Caribbean cruise",
                ),
              ),
            ] else ...[
              const SectionTitle('In my cellar'),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _paid,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Price paid',
                        prefixText: '\$',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _where,
                      decoration: const InputDecoration(
                        labelText: 'Where bought',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Quantity'),
                  const Spacer(),
                  IconButton.outlined(
                    onPressed: _b.quantity > 1
                        ? () => setState(
                            () => _b = _b.copyWith(quantity: _b.quantity - 1),
                          )
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '${_b.quantity}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: () => setState(
                      () => _b = _b.copyWith(quantity: _b.quantity + 1),
                    ),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<FillStatus>(
                segments: [
                  for (final s in FillStatus.values)
                    ButtonSegment(value: s, label: Text(s.label)),
                ],
                selected: {_b.fillStatus},
                onSelectionChanged: (s) => setState(() {
                  final status = s.first;
                  _b = _b.copyWith(
                    fillStatus: status,
                    fillPercent: () => status == FillStatus.opened
                        ? (_b.fillPercent ?? 100)
                        : null,
                    dateOpened: () => status == FillStatus.unopened
                        ? null
                        : (_b.dateOpened ?? DateTime.now()),
                  );
                }),
              ),
              if (_b.fillStatus == FillStatus.opened) ...[
                const SizedBox(height: 8),
                Text('About ${_b.fillPercent ?? 100}% left'),
                Slider(
                  value: (_b.fillPercent ?? 100).toDouble(),
                  min: 5,
                  max: 100,
                  divisions: 19,
                  label: '${_b.fillPercent ?? 100}%',
                  onChanged: (v) => setState(
                    () => _b = _b.copyWith(fillPercent: () => v.round()),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(
                        _b.dateAcquired,
                        (d) => setState(
                          () => _b = _b.copyWith(dateAcquired: () => d),
                        ),
                      ),
                      icon: const Icon(Icons.event),
                      label: Text('Acquired ${shortDate(_b.dateAcquired)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _b.fillStatus == FillStatus.unopened
                          ? null
                          : () => _pickDate(
                              _b.dateOpened,
                              (d) => setState(
                                () => _b = _b.copyWith(dateOpened: () => d),
                              ),
                            ),
                      icon: const Icon(Icons.event_available),
                      label: Text('Opened ${shortDate(_b.dateOpened)}'),
                    ),
                  ),
                ],
              ),
            ],
            if (_b.role.usesTastingNotes) ...[
              const SectionTitle('Tasting notes'),
              for (final (label, ctrl) in [
                ('Nose', _nose),
                ('Palate', _palate),
                ('Finish', _finish),
              ]) ...[
                TextFormField(
                  controller: ctrl,
                  maxLines: null,
                  decoration: InputDecoration(labelText: label),
                ),
                const SizedBox(height: 8),
                TagPicker(
                  bank: tastingWords(_b.type, _b.subStyle, label),
                  selected: _b.tastingTags,
                  onChanged: (t) =>
                      setState(() => _b = _b.copyWith(tastingTags: t)),
                ),
                const SizedBox(height: 12),
              ],
            ] else ...[
              const SectionTitle('Profile'),
              Text(
                'Sweetness: ${_b.sweetness == null ? 'not set' : sweetnessScale[_b.sweetness!]}',
              ),
              Slider(
                value: (_b.sweetness ?? 2).toDouble(),
                min: 0,
                max: (sweetnessScale.length - 1).toDouble(),
                divisions: sweetnessScale.length - 1,
                label: sweetnessScale[_b.sweetness ?? 2],
                onChanged: (v) => setState(
                  () => _b = _b.copyWith(sweetness: () => v.round()),
                ),
              ),
              Text(
                'Body: ${_b.body == null ? 'not set' : bodyScale[_b.body!]}',
              ),
              Slider(
                value: (_b.body ?? 1).toDouble(),
                min: 0,
                max: (bodyScale.length - 1).toDouble(),
                divisions: bodyScale.length - 1,
                label: bodyScale[_b.body ?? 1],
                onChanged: (v) =>
                    setState(() => _b = _b.copyWith(body: () => v.round())),
              ),
              const Text('Flavor'),
              const SizedBox(height: 4),
              TagPicker(
                bank: flavorTagGroups.values.expand((e) => e).toList(),
                selected: _b.flavorTags,
                onChanged: (t) =>
                    setState(() => _b = _b.copyWith(flavorTags: t)),
              ),
            ],
            const SectionTitle('Personal notes'),
            TextFormField(
              controller: _notes,
              maxLines: null,
              minLines: 2,
              decoration: const InputDecoration(
                hintText: 'Where you got it, who gave it to you, anything.',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('saveBottle'),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _pour && !_editing
                          ? 'NEXT: SCORE IT'
                          : widget.toCellar || !_editing
                          ? 'ADD TO CELLAR'
                          : 'SAVE CHANGES',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
