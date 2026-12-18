import 'package:equatable/equatable.dart';

enum Species { cat, dog, rabbit, other }

extension SpeciesLabel on Species {
  String get label => switch (this) {
    Species.cat => 'Cat',
    Species.dog => 'Dog',
    Species.rabbit => 'Rabbit',
    Species.other => 'Other',
  };
}

class Pet extends Equatable {
  const Pet({
    required this.id,
    required this.name,
    required this.species,
    this.breed = '',
    this.ageYears = 0,
  });

  static const int maxAge = 40;
  static const int maxNameLength = 24;

  final String id;
  final String name;
  final Species species;
  final String breed;
  final int ageYears;

  Pet copyWith({
    String? name,
    Species? species,
    String? breed,
    int? ageYears,
  }) => Pet(
    id: id,
    name: name ?? this.name,
    species: species ?? this.species,
    breed: breed ?? this.breed,
    ageYears: ageYears ?? this.ageYears,
  );

  static String? validateName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Name is required';
    if (v.length > maxNameLength) return 'Max $maxNameLength characters';
    return null;
  }

  static String? validateAge(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null; // optional, stored as 0
    final age = int.tryParse(v);
    if (age == null) return 'Whole years only';
    if (age < 0 || age > maxAge) return 'Between 0 and $maxAge';
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'species': species.name,
    'breed': breed,
    'ageYears': ageYears,
  };

  factory Pet.fromJson(Map<String, dynamic> json) => Pet(
    id: json['id'] as String,
    name: json['name'] as String,
    species: Species.values.asNameMap()[json['species']] ?? Species.other,
    breed: json['breed'] as String? ?? '',
    ageYears: json['ageYears'] as int? ?? 0,
  );

  @override
  List<Object?> get props => [id, name, species, breed, ageYears];
}
