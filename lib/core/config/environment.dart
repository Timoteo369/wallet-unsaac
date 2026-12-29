enum Environment {
  dev,
  prod;

  static Environment resolve(String? flavor, String value) {
    if (flavor == dev.name && value == dev.name) return dev;
    if (flavor == prod.name && value == prod.name) return prod;
    throw const FormatException(
      'APP_ENV debe coincidir con el flavor dev o prod.',
    );
  }

  String get packageId => switch (this) {
    dev => 'pe.edu.unsaac.wallet_unsaac.dev',
    prod => 'pe.edu.unsaac.wallet_unsaac',
  };

  bool get usesFirebase => this == prod;
}
