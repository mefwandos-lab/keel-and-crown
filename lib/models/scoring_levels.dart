/// What a score means for this spirit, at the level the judge has set.
/// The generic anchors in scoring.dart say how good a score is; these
/// say what that level smells and tastes like for whiskey versus gin
/// versus blanco tequila, so the words always match the number.
///
/// Drafted by Claude from Duane's scoring reference (section 7) for
/// Duane to review. Edit freely: each list is [poor, fair, good, excellent].
library;

import 'alcohol_type.dart';
import 'scoring.dart';

enum ScoreLevel { poor, fair, good, excellent }

/// Maps a score to a level through the criterion's own anchor bands:
/// the bottom two anchors are poor, then fair, good, excellent.
ScoreLevel levelFor(Criterion c, int score) {
  final i = c.anchors.indexOf(c.anchorFor(score));
  final n = c.anchors.length;
  if (i >= n - 1) return ScoreLevel.excellent;
  if (i == n - 2) return ScoreLevel.good;
  if (i == n - 3) return ScoreLevel.fair;
  return ScoreLevel.poor;
}

/// The spirit-specific line for [score], or null when there is none
/// (modifiers, and Look / Price / Availability, which read the same for
/// every spirit).
String? levelNote(AlcoholType type, String subStyle, Criterion c, int score) {
  final lines = _subStyleLevels[(type, subStyle, c)] ?? _levels[type]?[c];
  return lines?[levelFor(c, score).index];
}

const Map<AlcoholType, Map<Criterion, List<String>>> _levels = {
  AlcoholType.whiskey: {
    Criterion.nose: [
      'Ethanol, glue, sulfur or rubber. Little grain or cask comes through.',
      'Faint vanilla or caramel under the alcohol. Generic.',
      'Clear grain and cask: vanilla, caramel, spice, some fruit.',
      'Deep and layered: grain, cask, fruit (and smoke if the style has it) keep shifting.',
    ],
    Criterion.palate: [
      'Hot, bitter or sawdusty. Sweetness tastes added, or there is none.',
      'Some caramel and spice, but thin. The nose promised more.',
      'Sweetness, spice, fruit and oak in proportion. Delivers the nose.',
      'Rich and precise. Each sip adds something: fruit, spice, cask, depth.',
    ],
    Criterion.mouthfeel: [
      'Watery, or burns enough to distract. Harsh drying tannin.',
      'Light body, some prickle. Neither pleasant nor unpleasant.',
      'Some oil or cream, warming rather than burning.',
      'Oily, coating weight. Warmth without burn, even at high proof.',
    ],
    Criterion.finish: [
      'Gone at once, or turns bitter, drying or astringent.',
      'Short. A little oak or sweetness, then nothing.',
      'Medium length. Fades pleasantly with spice and oak.',
      'Long and evolving. Gets more interesting after you swallow.',
    ],
    Criterion.balance: [
      'Oak swamps the spirit, or the proof and heat take over.',
      'One element leads too hard: oak, sweetness, or alcohol.',
      'Oak supports the spirit. Proof fits. Finish casks woven in.',
      'Seamless. Grain, cask, proof and any finish feel like one whiskey.',
    ],
    Criterion.complexity: [
      'One note. Nothing changes with time or water.',
      'Two or three ideas, all predictable for the style.',
      'Connected layers, and it opens up with water or time.',
      'Keeps revealing new layers. A clear identity in its sub-style.',
    ],
  },
  AlcoholType.tequila: {
    Criterion.nose: [
      'Raw ethanol, artificial vanilla or candy. Agave missing or medicinal.',
      'Some agave, but flat or masked by sweetness or oak.',
      'Clear cooked agave, citrus, pepper. Aged: vanilla and spice with agave still there.',
      'Vivid agave with mineral, earthy, herbal layers. Oak (if any) adds without hiding it.',
    ],
    Criterion.palate: [
      'Syrupy, candy or bitter. Agave tastes artificial or absent.',
      'Agave is there but thin. Sweetness feels added.',
      'Real agave sweetness, pepper and citrus carry through.',
      'Layered, honest agave. Every sip adds pepper, mineral, fruit or spice.',
    ],
    Criterion.mouthfeel: [
      'Thin and burning, or a slick, syrupy weight that feels added.',
      'Light body with some raw heat.',
      'Creamy or oily, with a pepper tingle rather than burn.',
      'Full, natural oiliness. Lively pepper, no raw heat.',
    ],
    Criterion.finish: [
      'Bitter, burnt, or lingering candy and fake vanilla.',
      'Short. A little sweetness, then heat.',
      'Clean pepper and a sweet agave echo.',
      'Long agave and pepper that keep evolving. Clean to the end.',
    ],
    Criterion.balance: [
      'Heat or sweetness takes over. Oak flattens the agave.',
      'Uneven: too green, too sweet, or too much oak for the class.',
      'Heat and sweetness in proportion. Oak fits the age class.',
      'Seamless. Agave, heat, sweetness and any oak in perfect proportion.',
    ],
    Criterion.complexity: [
      'Flat or neutral. One note.',
      'Pleasant but simple agave.',
      'Agave layers that unfold. Clear agave identity.',
      'Mineral, earthy, place-driven agave that keeps unfolding.',
    ],
  },
  AlcoholType.mezcal: {
    Criterion.nose: [
      'Acrid, rubbery or ashtray smoke. Agave buried or medicinal.',
      'Smoke leads, agave faint behind it.',
      'Roasted agave and smoke together, with fruit, earth or herbs.',
      'Smoke, roasted agave, fruit, mineral and funk in distinct layers.',
    ],
    Criterion.palate: [
      'Bitter, burnt or ashy. Little agave sweetness.',
      'Smoky but simple. Agave flavor is thin.',
      'Roasted agave sweetness, smoke, pepper and earth in proportion.',
      'Deep, layered agave with smoke as one voice among many.',
    ],
    Criterion.mouthfeel: [
      'Thin and harsh, or burning enough to distract.',
      'Light body, some heat.',
      'Oily or creamy, warming.',
      'Full, mouth-coating texture. Warm without burn, even at high proof.',
    ],
    Criterion.finish: [
      'Ash, bitterness or burnt rubber that lingers.',
      'Short smoke, then gone.',
      'Smoke and agave fade together cleanly.',
      'Long, shifting finish: smoke, agave, mineral, fruit.',
    ],
    Criterion.balance: [
      'Smoke or heat swamps everything.',
      'Smoke leads too hard over the agave.',
      'Smoke and agave in proportion. Proof fits.',
      'Smoke, agave and earth feel like one mezcal.',
    ],
    Criterion.complexity: [
      'Just smoke.',
      'Smoke plus one or two simple notes.',
      'Distinct layers that open with time.',
      'Clear sense of agave variety and place. Keeps changing in the glass.',
    ],
  },
  AlcoholType.gin: {
    Criterion.nose: [
      'Harsh neutral spirit, soapy, perfumed, or pine cleaner.',
      'Faint juniper, or one botanical shouting over the rest.',
      'Fresh juniper (in classic styles), citrus peel, coriander, clean.',
      'Juniper leads a vivid, layered botanical bouquet that keeps shifting.',
    ],
    Criterion.palate: [
      'Hot, bitter or soapy. Botanicals muddled or artificial.',
      'Thin. Botanicals arrive all at once and fade.',
      'Botanicals arrive in a clear sequence. Sweet only if Old Tom.',
      'Precise sequence: juniper, citrus, spice, roots, each distinct.',
    ],
    Criterion.mouthfeel: [
      'Thin and sharp. Burns.',
      'Light, a little sharp.',
      'Silky or oily, warm rather than sharp.',
      'Plush and oily, holds its body with water.',
    ],
    Criterion.finish: [
      'Bitter, soapy or perfumed aftertaste.',
      'Short, mostly alcohol.',
      'Clean pine, coriander, pepper or peel.',
      'Long, clean and evolving botanicals.',
    ],
    Criterion.balance: [
      'One botanical dominates, or the alcohol does.',
      'Lopsided. Loses structure with water.',
      'One gin, not a list. Holds together with water.',
      'Perfectly integrated. Every botanical in its place, even diluted.',
    ],
    Criterion.complexity: [
      'One note.',
      'A few botanicals, predictable.',
      'Shifts from nose to finish and with water.',
      'Distinct identity that keeps revealing new botanicals.',
    ],
  },
  AlcoholType.rum: {
    Criterion.nose: [
      'Harsh young spirit, rubber, medicinal, or burnt-sugar coloring.',
      'Generic sweetness. Little molasses, fruit or cask.',
      'Molasses, brown sugar, tropical fruit, vanilla. Funk or grassy cane where the style has it.',
      'Deep and layered: molasses, fruit, cask, and funk or cane that keep shifting.',
    ],
    Criterion.palate: [
      'Cloying or sugared, or harsh and hot.',
      'Sweet and simple. Sweetness tastes added.',
      'Earned sweetness. Fruit, oak and spice in proportion for the style.',
      'Rich, precise, every sip adds fruit, spice, cask or funk.',
    ],
    Criterion.mouthfeel: [
      'Thin and burning, or syrupy.',
      'Light body, a little harsh.',
      'Body right for the style, oily rather than syrupy.',
      'Full, viscous, warm without burn.',
    ],
    Criterion.finish: [
      'Cloying, syrupy or bitter.',
      'Short sweetness, then heat.',
      'Sweetness fades cleanly with oak or funk.',
      'Long, carrying funk, fruit or oak that evolves.',
    ],
    Criterion.balance: [
      'Sweeter than cane and cask explain, or harsh.',
      'Sugar, oak or funk leads too hard.',
      'Sweetness, oak and funk in proportion for the style.',
      'Seamless. Nothing tastes added.',
    ],
    Criterion.complexity: [
      'One note: sugar or heat.',
      'Pleasant but simple.',
      'Layers across nose, palate and finish.',
      'Funk or fruit that evolves, with a clear identity.',
    ],
  },
  AlcoholType.vodka: {
    Criterion.nose: [
      'Harsh ethanol, chemical or off notes.',
      'Neutral with some sting.',
      'Clean, with a hint of grain, potato or sweetness.',
      'Pristine, with clear base character: bread, citrus, cream or pepper.',
    ],
    Criterion.palate: [
      'Hot, bitter or chemical.',
      'Clean but empty.',
      'Clean with subtle sweetness or grain.',
      'Clear base character and a hint of sweetness, very clean.',
    ],
    Criterion.mouthfeel: [
      'Thin and burning.',
      'Light and a little sharp.',
      'Smooth, some weight.',
      'Silky and creamy, no burn.',
    ],
    Criterion.finish: [
      'Bitter or burning.',
      'Short, a little heat.',
      'Clean and smooth.',
      'Clean, with a gentle lingering character.',
    ],
    Criterion.balance: [
      'Alcohol dominates.',
      'Slightly hot or slightly sweet for its own sake.',
      'Smooth and even.',
      'Perfectly even from first sip to finish.',
    ],
    Criterion.complexity: [
      'Nothing to find.',
      'One faint note.',
      'Subtle base character you can pick out.',
      'Distinct base character that rewards attention.',
    ],
  },
  AlcoholType.brandy: {
    Criterion.nose: [
      'Raw spirit, glue or artificial caramel.',
      'Generic sweetness and oak.',
      'Grape, dried fruit, vanilla, oak.',
      'Layered fruit, flowers, rancio, spice and oak.',
    ],
    Criterion.palate: [
      'Hot, sugary or bitter.',
      'Sweet and simple, thin fruit.',
      'Fruit, oak and spice in proportion.',
      'Rich fruit, rancio and spice, every sip adding something.',
    ],
    Criterion.mouthfeel: [
      'Thin and burning.',
      'Light, some heat.',
      'Round and warming.',
      'Supple, velvety, coating.',
    ],
    Criterion.finish: [
      'Bitter, hot or cloying.',
      'Short sweetness.',
      'Fruit and oak fade cleanly.',
      'Long and evolving: fruit, spice, rancio.',
    ],
    Criterion.balance: [
      'Sugar, oak or alcohol dominates.',
      'Leans too sweet or too woody.',
      'Fruit and oak in proportion for the age.',
      'Seamless. Age, fruit and oak as one.',
    ],
    Criterion.complexity: [
      'One note.',
      'Simple fruit and oak.',
      'Layers that open with time.',
      'Deep, distinct and still changing in the glass.',
    ],
  },
};

/// Sub-styles that read differently from their family.
const Map<(AlcoholType, String, Criterion), List<String>> _subStyleLevels = {
  (AlcoholType.tequila, 'Blanco', Criterion.nose): [
    'Raw ethanol, candy or artificial vanilla. Agave missing or medicinal.',
    'Faint agave, flat or overly sweet.',
    'Clear cooked agave, citrus peel, pepper, fresh herbal notes.',
    'Vivid cooked and fresh agave, citrus, pepper, mineral and earth in layers.',
  ],
  (AlcoholType.tequila, 'Blanco', Criterion.palate): [
    'Syrupy, candy or bitter. Any vanilla or oak sweetness here is a flaw.',
    'Agave present but thin or overly sweet.',
    'Real agave sweetness with pepper and citrus carrying through.',
    'Bright, layered agave: sweet, green, peppery and mineral, all clean.',
  ],
  (AlcoholType.tequila, 'Blanco', Criterion.finish): [
    'Bitter, or lingering candy sweetness.',
    'Short. A little agave, then heat.',
    'Clean pepper and a sweet agave echo.',
    'Long, clean agave and pepper that keep evolving.',
  ],
  (AlcoholType.tequila, 'Blanco', Criterion.balance): [
    'Clashing: heat or sweetness takes over, or tastes like something was added.',
    'Uneven: too green, too sweet, or too hot.',
    'Sound: cooked against fresh agave, bright against earthy, flavor against heat.',
    'Seamless: every pairing in proportion. No oak needed.',
  ],
};

/// Tasting words for Nose / Palate / Finish, per spirit and sub-style.
/// A starting point only; users can always type their own tag.
List<String> tastingWords(AlcoholType type, String subStyle, String part) {
  final base = _words[type] ?? _words[AlcoholType.whiskey]!;
  final words = part == 'Finish'
      ? [..._finishWords, ...?_finishExtras[type]]
      : base;
  final skip = _excluded[(type, subStyle)] ?? const <String>{};
  return [
    for (final w in words)
      if (!skip.contains(w)) w,
  ];
}

const _finishWords = [
  'Long',
  'Medium',
  'Short',
  'Warming',
  'Hot',
  'Dry',
  'Clean',
  'Silky',
  'Lingering sweetness',
  'Bitter',
];

const Map<AlcoholType, List<String>> _finishExtras = {
  AlcoholType.whiskey: ['Oak', 'Char', 'Baking spice', 'Pepper', 'Smoke'],
  AlcoholType.tequila: ['Black pepper', 'Cooked agave', 'Citrus', 'Oak'],
  AlcoholType.mezcal: ['Smoke', 'Roasted agave', 'Pepper', 'Mineral'],
  AlcoholType.gin: ['Pine', 'Coriander', 'Citrus peel', 'Pepper'],
  AlcoholType.rum: ['Molasses', 'Oak', 'Baking spice', 'Funk'],
  AlcoholType.vodka: ['Grain', 'Pepper'],
  AlcoholType.brandy: ['Dried fruit', 'Oak', 'Spice', 'Rancio'],
};

/// Words that don't belong to a sub-style (oak and smoke for an unaged
/// blanco, peat for bourbon).
const Map<(AlcoholType, String), Set<String>> _excluded = {
  (AlcoholType.tequila, 'Blanco'): {
    'Vanilla',
    'Caramel',
    'Oak',
    'Baking spice',
    'Cinnamon',
    'Smoke',
    'Butter',
  },
  (AlcoholType.tequila, 'Cristalino'): {'Smoke'},
  (AlcoholType.tequila, 'Reposado'): {'Smoke'},
  (AlcoholType.tequila, 'Añejo'): {'Smoke'},
  (AlcoholType.tequila, 'Extra Añejo'): {'Smoke'},
  (AlcoholType.whiskey, 'Bourbon'): {'Peat', 'Smoke'},
  (AlcoholType.whiskey, 'Rye'): {'Peat', 'Smoke'},
  (AlcoholType.whiskey, 'Canadian'): {'Peat'},
};

const Map<AlcoholType, List<String>> _words = {
  AlcoholType.whiskey: [
    'Vanilla',
    'Caramel',
    'Toffee',
    'Honey',
    'Brown sugar',
    'Cherry',
    'Apple',
    'Dried fruit',
    'Citrus',
    'Baking spice',
    'Rye spice',
    'Pepper',
    'Oak',
    'Char',
    'Nutty',
    'Chocolate',
    'Coffee',
    'Malt',
    'Corn',
    'Leather',
    'Tobacco',
    'Floral',
    'Sherry',
    'Smoke',
    'Peat',
  ],
  AlcoholType.tequila: [
    'Cooked agave',
    'Raw agave',
    'Citrus peel',
    'Lime',
    'Grapefruit',
    'Black pepper',
    'White pepper',
    'Herbal',
    'Green pepper',
    'Grass',
    'Mineral',
    'Earthy',
    'Olive brine',
    'Tropical fruit',
    'Floral',
    'Butter',
    'Vanilla',
    'Caramel',
    'Oak',
    'Baking spice',
    'Cinnamon',
  ],
  AlcoholType.mezcal: [
    'Smoke',
    'Roasted agave',
    'Raw agave',
    'Earthy',
    'Mineral',
    'Ash',
    'Citrus',
    'Tropical fruit',
    'Green pepper',
    'Herbal',
    'Black pepper',
    'Leather',
    'Funk',
    'Floral',
    'Brine',
  ],
  AlcoholType.gin: [
    'Juniper',
    'Pine',
    'Citrus peel',
    'Lemon',
    'Orange',
    'Grapefruit',
    'Coriander',
    'Angelica',
    'Orris',
    'Floral',
    'Lavender',
    'Rose',
    'Cucumber',
    'Cardamom',
    'Cassia',
    'Pepper',
    'Licorice',
    'Herbal',
    'Earthy',
    'Resinous',
  ],
  AlcoholType.rum: [
    'Molasses',
    'Brown sugar',
    'Burnt sugar',
    'Banana',
    'Pineapple',
    'Tropical fruit',
    'Coconut',
    'Vanilla',
    'Toffee',
    'Leather',
    'Tobacco',
    'Oak',
    'Baking spice',
    'Funk',
    'Olive brine',
    'Grassy cane',
    'Dried fruit',
    'Citrus',
    'Nutty',
    'Cola',
  ],
  AlcoholType.vodka: [
    'Clean',
    'Bread',
    'Grain',
    'Potato',
    'Citrus',
    'Pepper',
    'Cream',
    'Mineral',
    'Sweet',
    'Vanilla',
  ],
  AlcoholType.brandy: [
    'Grape',
    'Dried fruit',
    'Raisin',
    'Apricot',
    'Apple',
    'Pear',
    'Floral',
    'Vanilla',
    'Caramel',
    'Oak',
    'Baking spice',
    'Nutty',
    'Chocolate',
    'Rancio',
    'Leather',
    'Honey',
  ],
};
