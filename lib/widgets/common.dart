import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../models/bottle.dart';
import '../theme.dart';

/// Bottle photo, or a placeholder when there is none.
class BottlePhoto extends StatelessWidget {
  const BottlePhoto({super.key, required this.bottle, this.size = 64});
  final Bottle bottle;
  final double size;

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    final url = bottle.photoUrl;
    Widget child;
    if (url == null || url.isEmpty) {
      child = Icon(Icons.liquor, size: size * 0.55, color: skin.border);
    } else if (url.startsWith('data:')) {
      child = Image.memory(
        base64Decode(url.split(',').last),
        fit: BoxFit.cover,
        width: size,
        height: size,
      );
    } else {
      child = Image.network(
        url,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (_, _, _) => Icon(Icons.broken_image, color: skin.border),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: size,
        height: size,
        color: skin.parchmentDeep,
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// Wax-seal score badge.
class ScoreSeal extends StatelessWidget {
  const ScoreSeal({
    super.key,
    required this.text,
    this.size = 56,
    this.caption,
  });
  final String text;
  final String? caption;
  final double size;

  @override
  Widget build(BuildContext context) {
    final skin = KcSkin.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: skin.seal,
        border: Border.all(color: skin.headerDeep, width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(1, 2)),
        ],
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                text,
                style: TextStyle(
                  color: skin.gold,
                  fontFamily: 'Cinzel',
                  fontWeight: FontWeight.w800,
                  fontSize: size * 0.32,
                ),
              ),
            ),
          ),
          if (caption != null)
            Text(
              caption!,
              style: TextStyle(color: skin.gold, fontSize: size * 0.13),
            ),
        ],
      ),
    );
  }
}

/// Section heading in the illuminated style.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

String money(double? v) => v == null ? '—' : '\$${v.toStringAsFixed(2)}';

String shortDate(DateTime? d) =>
    d == null ? '—' : '${d.month}/${d.day}/${d.year}';
