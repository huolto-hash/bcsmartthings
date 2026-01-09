/// Roolit ja käyttöoikeudet
enum UserRole {
  /// Sovelluksen ylläpitäjä (Tuusulan Kylmähuolto Oy).
  superAdmin('Super Admin', 'Sovelluksen ylläpitäjä'),
  /// Yrityksen omistaja, joka voi hallita yrityksen tietoja.
  companyAdmin('Yrityksen ylläpitäjä', 'Yrityksen omistaja'),
  /// Yrityksen työntekijä, joka voi käyttää lomakkeita ja tehtäviä.
  employee('Työntekijä', 'Yrityksen työntekijä');

  final String displayName;
  final String description;

  const UserRole(this.displayName, this.description);
}

enum CompanyFeature {
  /// Lomakkeiden luonti ja täyttö.
  forms('Lomakkeet', 'Lomakkeiden luonti ja täyttö'),
  /// Työtehtävät ja huollot.
  tasks('Työtehtävät', 'Tehtävälista ja huollot'),
  /// Työntekijöiden hallinta.
  employees('Henkilöstö', 'Työntekijöiden hallinta'),
  /// Raporttien generointi.
  reports('Raportit', 'Raporttien generointi'),
  /// Kalenterinäkymä.
  calendar('Kalenteri', 'Kalenterinäkymä');

  final String displayName;
  final String description;

  const CompanyFeature(this.displayName, this.description);
}

/// Käyttäjämalli sovellukselle.
class User {
  /// Käyttäjän uniikki tunniste.
  final String id;
  /// Käyttäjän sähköpostiosoite.
  final String email;
  /// Käyttäjän etunimi.
  final String firstName;
  /// Käyttäjän sukunimi.
  final String lastName;
  /// Käyttäjän rooli järjestelmässä.
  final UserRole role;
  /// Käyttäjän yrityksen tunniste.
  final String companyId;
  /// Onko käyttäjätili aktiivinen.
  final bool isActive;
  /// Käyttäjän luontiaika.
  final DateTime createdAt;

  User({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.companyId,
    required this.isActive,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Käyttäjän koko nimi.
  String get fullName => '$firstName $lastName';

  /// Luo User-instanssin Map-objektista.
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as String,
      email: map['email'] as String,
      firstName: map['firstName'] as String,
      lastName: map['lastName'] as String,
      role: UserRole.values.firstWhere((e) => e.name == map['role']),
      companyId: map['companyId'] as String,
      isActive: map['isActive'] as bool,
      createdAt: map['createdAt'] != null 
          ? DateTime.parse(map['createdAt'] as String) 
          : DateTime.now(),
    );
  }

  /// Muuntaa User-instanssin Map-objektiksi.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'role': role.name,
      'companyId': companyId,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

/// Yritysmalli.
class Company {
  /// Yrityksen uniikki tunniste.
  final String id;
  /// Yrityksen nimi.
  final String name;
  /// Yrityksen logon URL-osoite.
  final String? logoUrl;
  /// Yrityksen sähköposti.
  final String? email;
  /// Yrityksen puhelinnumero.
  final String? phone;
  /// Yrityksen osoite.
  final String? address;
  /// Yrityksen postinumero.
  final String? postalCode;
  /// Yrityksen kaupunki.
  final String? city;
  /// Yrityksen verkkosivut.
  final String? website;
  /// Yrityksen kuvaus.
  final String? description;
  /// Y-tunnus.
  final String? businessId;
  /// Onko yritys aktiivinen.
  final bool isActive;
  /// Yrityksen käytössä olevat ominaisuudet.
  final Set<CompanyFeature> enabledFeatures;
  /// Yrityksen luontiaika.
  final DateTime createdAt;
  /// Viimeisin päivitys.
  final DateTime? updatedAt;

  Company({
    required this.id,
    required this.name,
    this.logoUrl,
    this.email,
    this.phone,
    this.address,
    this.postalCode,
    this.city,
    this.website,
    this.description,
    this.businessId,
    required this.isActive,
    required this.enabledFeatures,
    required this.createdAt,
    this.updatedAt,
  });

  /// Luo Company-instanssin Map-objektista.
  factory Company.fromMap(Map<String, dynamic> map) {
    final features = (map['enabled_features'] as List<dynamic>?)
        ?.map((e) => CompanyFeature.values.firstWhere((f) => f.name == e, orElse: () => CompanyFeature.forms))
        .toSet()
        ?? <CompanyFeature>{};

    return Company(
      id: map['id'] as String,
      name: map['name'] as String,
      logoUrl: map['logo_url'] as String?,
      email: map['email'] as String?,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      postalCode: map['postal_code'] as String?,
      city: map['city'] as String?,
      website: map['website'] as String?,
      description: map['description'] as String?,
      businessId: map['business_id'] as String?,
      isActive: map['is_active'] as bool? ?? true,
      enabledFeatures: features,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : null,
    );
  }

  /// Muuntaa Company-instanssin Map-objektiksi.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'logo_url': logoUrl,
      'email': email,
      'phone': phone,
      'address': address,
      'postal_code': postalCode,
      'city': city,
      'website': website,
      'description': description,
      'business_id': businessId,
      'is_active': isActive,
      'enabled_features': enabledFeatures.map((e) => e.name).toList(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  /// Kopioi muutetuilla arvoilla.
  Company copyWith({
    String? id,
    String? name,
    String? logoUrl,
    String? email,
    String? phone,
    String? address,
    String? postalCode,
    String? city,
    String? website,
    String? description,
    String? businessId,
    bool? isActive,
    Set<CompanyFeature>? enabledFeatures,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Company(
      id: id ?? this.id,
      name: name ?? this.name,
      logoUrl: logoUrl ?? this.logoUrl,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      postalCode: postalCode ?? this.postalCode,
      city: city ?? this.city,
      website: website ?? this.website,
      description: description ?? this.description,
      businessId: businessId ?? this.businessId,
      isActive: isActive ?? this.isActive,
      enabledFeatures: enabledFeatures ?? this.enabledFeatures,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Koko osoite merkkijonona.
  String get fullAddress {
    final parts = [address, postalCode, city].where((p) => p != null && p!.isNotEmpty);
    return parts.join(' ');
  }
}
