import 'package:flutter_test/flutter_test.dart';
import 'package:pawpaths/features/pets/bloc/pets_cubit.dart';
import 'package:pawpaths/features/pets/domain/pet.dart';

import '../../helpers.dart';

void main() {
  late PetsCubit cubit;

  setUp(() {
    mockHydratedStorage();
    cubit = PetsCubit(clock: () => DateTime.utc(2026, 1, 10));
  });

  tearDown(() => cubit.close());

  test('seeds three example pets with the first one active', () {
    expect(cubit.state.pets.map((p) => p.name), ['Mochi', 'Kuma', 'Pepper']);
    expect(cubit.state.activePet?.name, 'Mochi');
  });

  test('add trims input and appends the pet', () {
    final pet = cubit.add(
      name: '  Nori ',
      species: Species.rabbit,
      breed: ' Holland Lop ',
      ageYears: 2,
    );
    expect(pet, isNotNull);
    expect(cubit.state.pets.last.name, 'Nori');
    expect(cubit.state.pets.last.breed, 'Holland Lop');
  });

  test('add rejects an empty name or an impossible age', () {
    expect(cubit.add(name: '   ', species: Species.cat), isNull);
    expect(cubit.add(name: 'Old', species: Species.cat, ageYears: 41), isNull);
    expect(cubit.state.pets, hasLength(3));
  });

  test('ids stay unique when added in the same instant', () {
    final a = cubit.add(name: 'A', species: Species.cat)!;
    final b = cubit.add(name: 'B', species: Species.cat)!;
    expect(a.id, isNot(b.id));
  });

  test('update edits in place and validates', () {
    final kuma = cubit.state.pets[1];
    expect(cubit.update(kuma.copyWith(ageYears: 7)), isTrue);
    expect(cubit.state.pets[1].ageYears, 7);
    expect(cubit.update(kuma.copyWith(name: '')), isFalse);
    expect(cubit.state.pets[1].name, 'Kuma');
  });

  test('select switches the active pet; unknown ids are ignored', () {
    cubit.select('pepper');
    expect(cubit.state.activePet?.name, 'Pepper');
    cubit.select('nope');
    expect(cubit.state.activePet?.name, 'Pepper');
  });

  test('removing the active pet activates the next one', () {
    cubit.remove('mochi');
    expect(cubit.state.pets, hasLength(2));
    expect(cubit.state.activePet?.name, 'Kuma');
  });

  test('json round-trip', () {
    cubit.select('kuma');
    final restored = cubit.fromJson(cubit.toJson(cubit.state)!);
    expect(restored, cubit.state);
  });

  group('validators', () {
    test('name', () {
      expect(Pet.validateName(''), isNotNull);
      expect(Pet.validateName('x' * 25), isNotNull);
      expect(Pet.validateName('Mochi'), isNull);
    });

    test('age', () {
      expect(Pet.validateAge(''), isNull);
      expect(Pet.validateAge('3'), isNull);
      expect(Pet.validateAge('3.5'), isNotNull);
      expect(Pet.validateAge('-1'), isNotNull);
      expect(Pet.validateAge('41'), isNotNull);
    });
  });
}
