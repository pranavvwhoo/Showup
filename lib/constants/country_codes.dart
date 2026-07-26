class CountryCode {
  final String name;
  final String dialCode;
  final String flag;

  const CountryCode({
    required this.name,
    required this.dialCode,
    required this.flag,
  });
}

class CountryCodes {
  static const CountryCode defaultCountry = CountryCode(
    name: 'India',
    dialCode: '+91',
    flag: 'IN',
  );

  static const List<CountryCode> all = [
    defaultCountry,
    CountryCode(name: 'United States', dialCode: '+1', flag: 'US'),
    CountryCode(name: 'United Kingdom', dialCode: '+44', flag: 'GB'),
    CountryCode(name: 'United Arab Emirates', dialCode: '+971', flag: 'AE'),
    CountryCode(name: 'Singapore', dialCode: '+65', flag: 'SG'),
    CountryCode(name: 'Canada', dialCode: '+1', flag: 'CA'),
    CountryCode(name: 'Australia', dialCode: '+61', flag: 'AU'),
    CountryCode(name: 'Germany', dialCode: '+49', flag: 'DE'),
    CountryCode(name: 'France', dialCode: '+33', flag: 'FR'),
    CountryCode(name: 'Sri Lanka', dialCode: '+94', flag: 'LK'),
    CountryCode(name: 'Bangladesh', dialCode: '+880', flag: 'BD'),
    CountryCode(name: 'Nepal', dialCode: '+977', flag: 'NP'),
    CountryCode(name: 'Pakistan', dialCode: '+92', flag: 'PK'),
    CountryCode(name: 'Malaysia', dialCode: '+60', flag: 'MY'),
    CountryCode(name: 'Philippines', dialCode: '+63', flag: 'PH'),
    CountryCode(name: 'Indonesia', dialCode: '+62', flag: 'ID'),
    CountryCode(name: 'Saudi Arabia', dialCode: '+966', flag: 'SA'),
    CountryCode(name: 'Qatar', dialCode: '+974', flag: 'QA'),
    CountryCode(name: 'South Africa', dialCode: '+27', flag: 'ZA'),
    CountryCode(name: 'Japan', dialCode: '+81', flag: 'JP'),
  ];

  static CountryCode fromDialCode(String? code) {
    if (code == null || code.isEmpty) return defaultCountry;
    final normalized = code.startsWith('+') ? code : '+$code';
    for (final c in all) {
      if (c.dialCode == normalized) return c;
    }
    return CountryCode(name: 'Other', dialCode: normalized, flag: '--');
  }
}
