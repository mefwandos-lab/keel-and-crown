/// Controlled alcohol-type list and the Role each type maps to
/// (App Project Plan, sections 5.1, 5.3 and 5.4).
library;

enum Role {
  baseSpirit('Base Spirit'),
  modifierWine('Fortified / Modifier Wine'),
  liqueur('Liqueur / Cordial'),
  bitters('Bitters'),
  syrup('Syrup / Other Mixer');

  const Role(this.label);
  final String label;

  /// Base spirits use Nose / Palate / Finish. Every other role uses the
  /// Sweetness / Body / Flavor tag model.
  bool get usesTastingNotes => this == Role.baseSpirit;
}

enum AlcoholType {
  whiskey('Whiskey', Role.baseSpirit),
  vodka('Vodka', Role.baseSpirit),
  gin('Gin', Role.baseSpirit),
  rum('Rum', Role.baseSpirit),
  tequila('Tequila', Role.baseSpirit),
  mezcal('Mezcal', Role.baseSpirit),
  brandy('Brandy & Cognac', Role.baseSpirit),
  sweetVermouth('Sweet Vermouth', Role.modifierWine),
  dryVermouth('Dry Vermouth', Role.modifierWine),
  sherry('Sherry', Role.modifierWine),
  port('Port', Role.modifierWine),
  liqueur('Liqueur', Role.liqueur),
  bitters('Bitters', Role.bitters),
  syrup('Syrup / Mixer', Role.syrup);

  const AlcoholType(this.label, this.role);
  final String label;

  /// Role is always derived from the type, never entered by the user.
  final Role role;

  /// Tequila and Mezcal carry an additive-free flag (Start Here, locked).
  bool get hasAdditiveFreeFlag =>
      this == AlcoholType.tequila || this == AlcoholType.mezcal;

  static AlcoholType fromName(String? name) => AlcoholType.values.firstWhere(
    (t) => t.name == name,
    orElse: () => AlcoholType.whiskey,
  );
}

/// Production and style fields per base-spirit category (section 5.4).
/// Each entry is a field label and, when it is a pick list, its options.
const Map<AlcoholType, Map<String, List<String>>> productionTerms = {
  AlcoholType.whiskey: {'Mash bill': []},
  AlcoholType.gin: {
    'Style': [
      'London Dry',
      'Old Tom',
      'Plymouth',
      'Sloe',
      'Barrel-Aged',
      'Contemporary / American',
      'Navy Strength',
    ],
    'Botanical direction': [
      'Juniper-forward',
      'Citrus-forward',
      'Floral-forward',
      'Herbal-forward',
    ],
    'Botanical bill': [],
  },
  AlcoholType.vodka: {
    'Base material': ['Grain', 'Potato', 'Corn', 'Wheat', 'Fruit', 'Other'],
    'Texture': ['Crisp / clean', 'Creamy / rounded'],
  },
  AlcoholType.rum: {
    'Style': ['Light / silver', 'Gold', 'Dark', 'Spiced', 'Agricole'],
  },
  AlcoholType.tequila: {
    'Category': ['Blanco', 'Reposado', 'Añejo', 'Extra Añejo'],
  },
  AlcoholType.mezcal: {
    'Agave type': [],
    'Region': [],
    'Roast / smoke': ['Light', 'Medium', 'Heavy'],
  },
  AlcoholType.brandy: {
    'Aging tier': ['VS', 'VSOP', 'XO', 'Other'],
  },
};

/// Nose / Palate / Finish word bank (section 5.4). A starting point only;
/// users can always type their own tag.
const Map<String, List<String>> tastingWordBank = {
  'Nose': [
    'Roasted nuts',
    'Brown sugar',
    'Vanilla',
    'Cherry',
    'Caramel',
    'Orange zest',
    'Toffee',
    'Baking spice',
    'Dried fruit',
    'Chocolate',
    'Baked apple',
    'Hazelnut',
    'Toasted oak',
    'Agave',
    'Vegetal',
    'Molasses',
    'Juniper',
    'Citrus',
    'Floral',
    'Smoke',
  ],
  'Palate': [
    'Full-bodied',
    'Viscous',
    'Toffee',
    'Caramel',
    'Nutty',
    'Creamy vanilla',
    'Honey',
    'Rye pepper',
    'Oily',
    'Sherry bomb',
    'Dark cherry',
    'Spicy oak',
    'Ginger',
    'Dark chocolate',
    'Ripe fruit',
    'Black pepper',
    'Funky',
    'Earthy',
    'Brine',
    'Herbal',
  ],
  'Finish': [
    'Long',
    'Short',
    'Warming',
    'Dry',
    'Oak char',
    'Black pepper',
    'Cinnamon',
    'Lemon peel',
    'Lingering sweetness',
    'Silky',
    'Red fruit',
    'Smoky',
    'Hot',
  ],
};

/// Sweetness and Body scales for modifiers (section 5.3).
const List<String> sweetnessScale = [
  'Bone Dry',
  'Dry',
  'Off-Dry',
  'Sweet',
  'Very Sweet',
];
const List<String> bodyScale = ['Light', 'Medium', 'Full / Rich'];

/// Flavor tag groups for modifiers (section 5.3).
const Map<String, List<String>> flavorTagGroups = {
  'Botanical / Herbal': ['Herbal', 'Botanical', 'Piney', 'Grassy'],
  'Fruity / Citrus': ['Citrus', 'Stone fruit', 'Dark fruit', 'Tropical'],
  'Spiced / Warm': ['Baking spice', 'Peppery', 'Warming'],
  'Smoky / Charred': ['Smoky', 'Charred', 'Peaty'],
  'Oaky / Vanilla': ['Oaky', 'Vanilla', 'Caramel'],
  'Nutty': ['Nutty', 'Toasted'],
  'Floral': ['Floral', 'Perfumed'],
  'Bitter': ['Bitter', 'Citrus-peel bitter', 'Herbal-bitter'],
  'Savory': ['Savory', 'Umami', 'Briny'],
};

/// Standard bottle sizes in ml, offered as a picker plus custom entry.
const List<int> standardVolumesMl = [50, 200, 375, 700, 750, 1000, 1750];
