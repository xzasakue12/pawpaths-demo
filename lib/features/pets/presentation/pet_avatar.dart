import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/pet.dart';

Color speciesColor(Species s) => switch (s) {
  Species.cat => AppTheme.amber,
  Species.dog => AppTheme.info,
  Species.rabbit => const Color(0xFFF472B6),
  Species.other => AppTheme.safe,
};

IconData speciesIcon(Species s) => switch (s) {
  Species.rabbit => Icons.cruelty_free_rounded,
  _ => Icons.pets_rounded,
};

String petDetails(Pet p) {
  final parts = [
    p.species.label,
    if (p.breed.isNotEmpty) p.breed,
    p.ageYears == 1 ? '1 yr' : '${p.ageYears} yrs',
  ];
  return parts.join(' · ');
}

/// Initial letter on a species-coloured disc with a small species badge.
class PetAvatar extends StatelessWidget {
  const PetAvatar({required this.pet, this.size = 48, super.key});

  final Pet pet;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = speciesColor(pet.species);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color.withValues(alpha: 0.38),
                  color.withValues(alpha: 0.14),
                ],
              ),
              border: Border.all(color: color.withValues(alpha: 0.5)),
            ),
            child: Text(
              pet.name.isEmpty ? '?' : pet.name.characters.first.toUpperCase(),
              style: TextStyle(
                color: color,
                fontSize: size * 0.42,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppTheme.canvas,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.border),
              ),
              child: Icon(
                speciesIcon(pet.species),
                size: size * 0.24,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
