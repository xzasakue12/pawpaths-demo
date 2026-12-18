import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../tracking/bloc/tracking_bloc.dart';
import '../../tracking/domain/geo.dart';
import '../bloc/pets_cubit.dart';
import '../domain/pet.dart';
import 'pet_avatar.dart';
import 'pet_form_sheet.dart';

class PetsPage extends StatelessWidget {
  const PetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pets = context.watch<PetsCubit>().state;
    final active = pets.activePet;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-pet'),
        onPressed: () => showPetFormSheet(context),
        backgroundColor: AppTheme.amber,
        foregroundColor: AppTheme.canvas,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add pet',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            const PageTitle(
              title: 'Pets',
              subtitle: 'Choose who to track. Profiles stay on this device.',
            ),
            const SizedBox(height: 16),
            if (active != null)
              FadeSlideIn(child: _ActivePetCard(pet: active))
            else
              const Panel(
                child: Text(
                  'No pets yet. Add one to start tracking.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ),
            SectionLabel('All pets (${pets.pets.length})'),
            for (var i = 0; i < pets.pets.length; i++)
              FadeSlideIn(
                key: ValueKey(pets.pets[i].id),
                index: i + 1,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _PetTile(
                    pet: pets.pets[i],
                    active: pets.pets[i].id == active?.id,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActivePetCard extends StatelessWidget {
  const _ActivePetCard({required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context) {
    final t = context.watch<TrackingBloc>().state;
    final trackingThis = t.isTracking && t.petName == pet.name;
    final last = t.sessions.where((s) => s.petName == pet.name).firstOrNull;
    final color = speciesColor(pet.species);

    final String status;
    final Color statusColor;
    if (trackingThis) {
      final d = t.distanceFromCenterM;
      status = d == null
          ? 'Tracking now · locating…'
          : 'Tracking now · ${formatDistance(d)} from home';
      statusColor = t.alertActive ? AppTheme.danger : AppTheme.safe;
    } else if (last != null) {
      status =
          'Last walk ${formatDay(last.endedAt)} · '
          '${formatDistance(last.distanceM)} in ${formatDuration(last.duration)}';
      statusColor = AppTheme.textSecondary;
    } else {
      status = 'Not tracked yet';
      statusColor = AppTheme.textMuted;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(color.withValues(alpha: 0.16), AppTheme.surface),
            AppTheme.surface,
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PetAvatar(pet: pet, size: 60),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ACTIVE PET',
                      style: TextStyle(
                        color: color,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      pet.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      petDetails(pet),
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                trackingThis ? Icons.gps_fixed_rounded : Icons.history_rounded,
                size: 16,
                color: statusColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => context.go('/track'),
            icon: const Icon(Icons.map_rounded, size: 18),
            label: Text(trackingThis ? 'Open live map' : 'Track on map'),
          ),
        ],
      ),
    );
  }
}

class _PetTile extends StatelessWidget {
  const _PetTile({required this.pet, required this.active});

  final Pet pet;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.read<PetsCubit>().select(pet.id),
        child: AnimatedContainer(
          duration: Motion.of(context, const Duration(milliseconds: 220)),
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active
                  ? AppTheme.amber.withValues(alpha: 0.6)
                  : AppTheme.border,
            ),
          ),
          child: Row(
            children: [
              PetAvatar(pet: pet, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      petDetails(pet),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (active)
                const Padding(
                  padding: EdgeInsets.only(right: 2),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.amber,
                    size: 22,
                  ),
                ),
              IconButton(
                tooltip: 'Edit ${pet.name}',
                onPressed: () => showPetFormSheet(context, pet: pet),
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
