/// What a judge looks for under each criterion, per spirit (Duane's
/// scoring reference, section 7). The scale and anchors never change.
library;

import 'alcohol_type.dart';
import 'scoring.dart';

class SpiritGuidance {
  const SpiritGuidance({
    required this.lookFor,
    required this.flavorTags,
    required this.commonFlaws,
    this.subStyleNotes = const {},
  });

  final Map<Criterion, String> lookFor;
  final List<String> flavorTags;
  final String commonFlaws;

  /// Extra notes for one sub-style and criterion.
  final Map<(String, Criterion), String> subStyleNotes;
}

const _value =
    'Price against same-tier bottles (up to 7). Easy to find at or near '
    'retail (up to 3).';

const Map<AlcoholType, SpiritGuidance> spiritGuidance = {
  AlcoholType.whiskey: SpiritGuidance(
    lookFor: {
      Criterion.look:
          'Liquid: clean, bright, natural depth for the age. '
          'Package: bottle, label, box, shelf presence.',
      Criterion.nose:
          'Grain, then cask (vanilla, caramel, char, spice), then '
          'fruit, then smoke if the style has it. Clean, no ethanol sting.',
      Criterion.palate:
          'Delivers what the nose promised. Sweetness, spice, '
          'fruit, oak in proportion, with depth.',
      Criterion.mouthfeel:
          'Oily, creamy, waxy, or thin. Coating weight. '
          'Warmth versus burn. Pleasant versus drying tannin.',
      Criterion.finish:
          'Length. Fades pleasantly or gets interesting, not '
          'bitter, drying, or astringent.',
      Criterion.balance:
          'Oak supports the spirit, not overwhelms it. '
          'Finishes woven in. Age and proof fit the label.',
      Criterion.complexity:
          'Connected layers. Changes with water or time in '
          'the glass. Clear identity within its sub-style.',
      Criterion.price: _value,
      Criterion.availability: _value,
    },
    flavorTags: [
      'vanilla',
      'caramel',
      'toffee',
      'honey',
      'cherry',
      'apple',
      'dried fruit',
      'citrus',
      'baking spice',
      'rye spice',
      'pepper',
      'oak',
      'char',
      'nutty',
      'chocolate',
      'coffee',
      'smoke',
      'peat',
      'floral',
      'malt',
      'corn',
      'leather',
      'tobacco',
    ],
    commonFlaws:
        'Ethanol heat, sulfur or rubber, cardboard, sawdust '
        'bitterness, added-tasting sweetness, thin body.',
  ),
  AlcoholType.tequila: SpiritGuidance(
    lookFor: {
      Criterion.look:
          'Liquid: blanco clear, aged natural color. Package: '
          'bottle, label, box, shelf presence.',
      Criterion.nose:
          'Cooked agave, citrus peel, pepper, herbal or vegetal '
          '(fresh is good), mineral, earthy. Aged: vanilla, spice, agave '
          'still present.',
      Criterion.palate:
          'Real agave sweetness, not syrup. Pepper and citrus '
          'carry through. Oak must not flatten agave.',
      Criterion.mouthfeel:
          'Oily or creamy versus thin. Pepper tingle versus '
          'raw burn. Any slick, syrupy weight that feels added.',
      Criterion.finish:
          'Blanco: clean, peppery, sweet-agave echo. Aged: warm '
          'spice, no bitterness or lingering candy.',
      Criterion.balance:
          'Heat against sweetness. Raw green versus burnt or '
          'flat. Oak and agave in proportion, oak level fits the age class.',
      Criterion.complexity:
          'Agave layers that unfold, oak adds without '
          'erasing. Clear agave identity. Mineral, earthy, place-driven is a '
          'plus.',
      Criterion.price: _value,
      Criterion.availability: _value,
    },
    flavorTags: [
      'cooked agave',
      'raw agave',
      'citrus peel',
      'lime',
      'grapefruit',
      'black pepper',
      'white pepper',
      'herbal',
      'green pepper',
      'grass',
      'mineral',
      'earthy',
      'olive brine',
      'vanilla',
      'caramel',
      'oak',
      'baking spice',
      'tropical fruit',
      'floral',
      'smoke',
      'butter',
      'cinnamon',
    ],
    commonFlaws:
        'Raw ethanol burn, cloying or candy sweetness, artificial '
        'vanilla, flat neutral, bitter or burnt, medicinal.',
    subStyleNotes: {
      ('Blanco', Criterion.balance):
          'PROPOSED, not yet confirmed by Duane. '
          'Three pairings, no oak: cooked-agave sweetness against fresh green '
          'agave; bright (citrus, pepper, herbal) against earthy and mineral; '
          'flavor against heat. 15 Seamless, 11 Sound, 8 Uneven, 4 Disjoint, '
          '0 Clashing. Proportion, not intensity.',
    },
  ),
  AlcoholType.gin: SpiritGuidance(
    lookFor: {
      Criterion.look:
          'Liquid: clear, bright (botanical color is style, cloud '
          'with water is normal). Package: bottle, label, shelf presence.',
      Criterion.nose:
          'Juniper as the lead in classic styles, then citrus '
          'peel, coriander, earthy roots, floral, spice. Fresh and clean.',
      Criterion.palate:
          'Sequence: how botanicals arrive across the sip. '
          'Sweetness only for Old Tom.',
      Criterion.mouthfeel:
          'Oily or silky versus thin. Cooling, warming, or '
          'drying effects. Body after water. Warm, not sharp.',
      Criterion.finish:
          'What lingers: pine, coriander, pepper, peel. Clean '
          'is good. Bitter, soapy, or perfumed is not.',
      Criterion.balance:
          'Taste again with water: does it hold its '
          'structure? One gin, not a list. Alcohol warm, not sharp.',
      Criterion.complexity:
          'Layers that shift from nose to finish and with '
          'water. Clear identity. Juniper still present in modern styles.',
      Criterion.price: _value,
      Criterion.availability: _value,
    },
    flavorTags: [
      'juniper',
      'pine',
      'citrus peel',
      'lemon',
      'orange',
      'grapefruit',
      'coriander',
      'angelica',
      'orris',
      'floral',
      'lavender',
      'rose',
      'cucumber',
      'cardamom',
      'cassia',
      'pepper',
      'licorice',
      'herbal',
      'earthy',
      'sweet',
      'creamy',
      'resinous',
    ],
    commonFlaws:
        'Harsh neutral burn, one botanical dominating, soapy or '
        'perfumey, pine cleaner, artificial sweetness, thin once diluted.',
  ),
  AlcoholType.rum: SpiritGuidance(
    lookFor: {
      Criterion.look:
          'Liquid: natural amber for the age, color alone earns '
          'nothing. Package: bottle, label, box, shelf presence.',
      Criterion.nose:
          'Molasses, brown sugar, banana, pineapple, vanilla, '
          'leather. Funk is a plus in high-ester styles. Grassy cane in '
          'agricole. Clean and soft in Spanish styles.',
      Criterion.palate:
          'Does the sweetness taste earned? Fruit, oak, spice '
          'in proportion for the style. Dry styles should not taste sugared.',
      Criterion.mouthfeel:
          'Body for the style, light to heavy. Oily or '
          'viscous versus thin. Syrupy versus dry. How the alcohol feels.',
      Criterion.finish:
          'Sweetness fades cleanly, not cloying or syrupy. '
          'Length, and funk or oak that carries through.',
      Criterion.balance:
          'Judge the liquid. Sweeter than cane and cask '
          'explain loses points. Tropical aging is faster, so judge oak and '
          'fit to the label, not years.',
      Criterion.complexity:
          'Layers across nose, palate, finish. Funk that '
          'evolves counts, funk that only shouts does not. Clear identity.',
      Criterion.price: _value,
      Criterion.availability: _value,
    },
    flavorTags: [
      'molasses',
      'brown sugar',
      'burnt sugar',
      'banana',
      'pineapple',
      'tropical fruit',
      'coconut',
      'vanilla',
      'toffee',
      'leather',
      'tobacco',
      'oak',
      'baking spice',
      'funk',
      'olive brine',
      'grassy cane',
      'earthy',
      'dried fruit',
      'citrus',
      'smoke',
      'nutty',
      'cola',
    ],
    commonFlaws:
        'Cloying sugar, burnt-sugar or caramel color flavor, harsh '
        'young spirit, thin body, rubbery or medicinal notes.',
  ),
};
