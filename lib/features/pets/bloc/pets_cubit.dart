import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../domain/pet.dart';

class PetsState extends Equatable {
  const PetsState({this.pets = const [], this.activeId});

  final List<Pet> pets;
  final String? activeId;

  Pet? get activePet {
    for (final p in pets) {
      if (p.id == activeId) return p;
    }
    return pets.isEmpty ? null : pets.first;
  }

  @override
  List<Object?> get props => [pets, activeId];
}

/// Pet profiles (name, species, breed, age), saved on the device.
class PetsCubit extends HydratedCubit<PetsState> {
  PetsCubit({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(seed);

  final DateTime Function() _clock;
  int _seq = 0;

  /// Example profiles so the demo is not empty on first open.
  static const PetsState seed = PetsState(
    pets: [
      Pet(
        id: 'mochi',
        name: 'Mochi',
        species: Species.cat,
        breed: 'Scottish Fold',
        ageYears: 3,
      ),
      Pet(
        id: 'kuma',
        name: 'Kuma',
        species: Species.cat,
        breed: 'Thai domestic',
        ageYears: 6,
      ),
      Pet(
        id: 'pepper',
        name: 'Pepper',
        species: Species.dog,
        breed: 'Beagle',
        ageYears: 4,
      ),
    ],
    activeId: 'mochi',
  );

  /// Returns the new pet, or null when the input is invalid.
  Pet? add({
    required String name,
    required Species species,
    String breed = '',
    int ageYears = 0,
  }) {
    if (Pet.validateName(name) != null) return null;
    if (ageYears < 0 || ageYears > Pet.maxAge) return null;
    final pet = Pet(
      id: 'p${_clock().microsecondsSinceEpoch}${_seq++}',
      name: name.trim(),
      species: species,
      breed: breed.trim(),
      ageYears: ageYears,
    );
    emit(
      PetsState(pets: [...state.pets, pet], activeId: state.activeId ?? pet.id),
    );
    return pet;
  }

  bool update(Pet pet) {
    if (Pet.validateName(pet.name) != null) return false;
    if (pet.ageYears < 0 || pet.ageYears > Pet.maxAge) return false;
    final i = state.pets.indexWhere((p) => p.id == pet.id);
    if (i < 0) return false;
    final pets = [...state.pets]
      ..[i] = pet.copyWith(name: pet.name.trim(), breed: pet.breed.trim());
    emit(PetsState(pets: pets, activeId: state.activeId));
    return true;
  }

  void remove(String id) {
    final pets = state.pets.where((p) => p.id != id).toList();
    final active = state.activeId == id
        ? (pets.isEmpty ? null : pets.first.id)
        : state.activeId;
    emit(PetsState(pets: pets, activeId: active));
  }

  void select(String id) {
    if (state.pets.any((p) => p.id == id)) {
      emit(PetsState(pets: state.pets, activeId: id));
    }
  }

  @override
  PetsState? fromJson(Map<String, dynamic> json) {
    try {
      return PetsState(
        pets: (json['pets'] as List)
            .map((e) => Pet.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        activeId: json['activeId'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Map<String, dynamic>? toJson(PetsState state) => {
    'pets': state.pets.map((p) => p.toJson()).toList(),
    'activeId': state.activeId,
  };
}
