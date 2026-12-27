/// One row in a "choose a language / location" list.
class PickOption {
  final String? id; // null = the "no preference" row, e.g. Worldwide
  final String label;
  final String? hint;
  const PickOption(this.id, this.label, [this.hint]);
}

/// Languages a bookclub can choose. Stored as ISO 639 codes ('en'), so labels
/// can change without breaking saved clubs.
const List<PickOption> kLanguages = [
  PickOption('en', 'English'),
  PickOption('ar', 'Arabic'),
  PickOption('bn', 'Bengali'),
  PickOption('zh', 'Chinese'),
  PickOption('cs', 'Czech'),
  PickOption('da', 'Danish'),
  PickOption('nl', 'Dutch'),
  PickOption('fil', 'Filipino'),
  PickOption('fi', 'Finnish'),
  PickOption('fr', 'French'),
  PickOption('de', 'German'),
  PickOption('el', 'Greek'),
  PickOption('he', 'Hebrew'),
  PickOption('hi', 'Hindi'),
  PickOption('hu', 'Hungarian'),
  PickOption('id', 'Indonesian'),
  PickOption('it', 'Italian'),
  PickOption('ja', 'Japanese'),
  PickOption('ko', 'Korean'),
  PickOption('ms', 'Malay'),
  PickOption('ml', 'Malayalam'),
  PickOption('no', 'Norwegian'),
  PickOption('fa', 'Persian'),
  PickOption('pl', 'Polish'),
  PickOption('pt', 'Portuguese'),
  PickOption('pa', 'Punjabi'),
  PickOption('ro', 'Romanian'),
  PickOption('ru', 'Russian'),
  PickOption('es', 'Spanish'),
  PickOption('sw', 'Swahili'),
  PickOption('sv', 'Swedish'),
  PickOption('ta', 'Tamil'),
  PickOption('th', 'Thai'),
  PickOption('tr', 'Turkish'),
  PickOption('uk', 'Ukrainian'),
  PickOption('ur', 'Urdu'),
  PickOption('vi', 'Vietnamese'),
];

/// Where a club is based. Stored as ISO 3166 codes ('BH'); null = worldwide.
/// It only helps people find each other, it never blocks anyone from joining.
const List<PickOption> kLocations = [
  PickOption(null, 'Worldwide', 'Anyone can join from anywhere'),
  PickOption('DZ', 'Algeria'),
  PickOption('AR', 'Argentina'),
  PickOption('AU', 'Australia'),
  PickOption('AT', 'Austria'),
  PickOption('BH', 'Bahrain'),
  PickOption('BD', 'Bangladesh'),
  PickOption('BE', 'Belgium'),
  PickOption('BR', 'Brazil'),
  PickOption('CA', 'Canada'),
  PickOption('CL', 'Chile'),
  PickOption('CN', 'China'),
  PickOption('CO', 'Colombia'),
  PickOption('CZ', 'Czechia'),
  PickOption('DK', 'Denmark'),
  PickOption('EG', 'Egypt'),
  PickOption('FI', 'Finland'),
  PickOption('FR', 'France'),
  PickOption('DE', 'Germany'),
  PickOption('GH', 'Ghana'),
  PickOption('GR', 'Greece'),
  PickOption('HK', 'Hong Kong'),
  PickOption('HU', 'Hungary'),
  PickOption('IN', 'India'),
  PickOption('ID', 'Indonesia'),
  PickOption('IQ', 'Iraq'),
  PickOption('IE', 'Ireland'),
  PickOption('IL', 'Israel'),
  PickOption('IT', 'Italy'),
  PickOption('JP', 'Japan'),
  PickOption('JO', 'Jordan'),
  PickOption('KE', 'Kenya'),
  PickOption('KW', 'Kuwait'),
  PickOption('LB', 'Lebanon'),
  PickOption('LY', 'Libya'),
  PickOption('MY', 'Malaysia'),
  PickOption('MX', 'Mexico'),
  PickOption('MA', 'Morocco'),
  PickOption('NP', 'Nepal'),
  PickOption('NL', 'Netherlands'),
  PickOption('NZ', 'New Zealand'),
  PickOption('NG', 'Nigeria'),
  PickOption('NO', 'Norway'),
  PickOption('OM', 'Oman'),
  PickOption('PK', 'Pakistan'),
  PickOption('PS', 'Palestine'),
  PickOption('PE', 'Peru'),
  PickOption('PH', 'Philippines'),
  PickOption('PL', 'Poland'),
  PickOption('PT', 'Portugal'),
  PickOption('QA', 'Qatar'),
  PickOption('RO', 'Romania'),
  PickOption('RU', 'Russia'),
  PickOption('SA', 'Saudi Arabia'),
  PickOption('SG', 'Singapore'),
  PickOption('ZA', 'South Africa'),
  PickOption('KR', 'South Korea'),
  PickOption('ES', 'Spain'),
  PickOption('LK', 'Sri Lanka'),
  PickOption('SD', 'Sudan'),
  PickOption('SE', 'Sweden'),
  PickOption('CH', 'Switzerland'),
  PickOption('SY', 'Syria'),
  PickOption('TW', 'Taiwan'),
  PickOption('TH', 'Thailand'),
  PickOption('TN', 'Tunisia'),
  PickOption('TR', 'Turkey'),
  PickOption('UA', 'Ukraine'),
  PickOption('AE', 'United Arab Emirates'),
  PickOption('GB', 'United Kingdom'),
  PickOption('US', 'United States'),
  PickOption('VN', 'Vietnam'),
  PickOption('YE', 'Yemen'),
];

String? _label(List<PickOption> list, String? id) {
  for (final o in list) {
    if (o.id == id) return o.label;
  }
  return null;
}

String? languageLabel(String? id) => id == null ? null : _label(kLanguages, id);
String locationLabel(String? id) => _label(kLocations, id) ?? 'Worldwide';
