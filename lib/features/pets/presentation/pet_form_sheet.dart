import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../bloc/pets_cubit.dart';
import '../domain/pet.dart';
import 'pet_avatar.dart';

Future<void> showPetFormSheet(BuildContext context, {Pet? pet}) {
  final cubit = context.read<PetsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: PetFormSheet(pet: pet),
    ),
  );
}

/// Add / edit form: name, species, breed and age, as in the research app.
class PetFormSheet extends StatefulWidget {
  const PetFormSheet({this.pet, super.key});

  final Pet? pet;

  @override
  State<PetFormSheet> createState() => _PetFormSheetState();
}

class _PetFormSheetState extends State<PetFormSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.pet?.name ?? '');
  late final _breed = TextEditingController(text: widget.pet?.breed ?? '');
  late final _age = TextEditingController(
    text: widget.pet == null ? '' : '${widget.pet!.ageYears}',
  );
  late Species _species = widget.pet?.species ?? Species.cat;

  bool get _editing => widget.pet != null;

  @override
  void dispose() {
    _name.dispose();
    _breed.dispose();
    _age.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<PetsCubit>();
    final age = int.tryParse(_age.text.trim()) ?? 0;
    if (_editing) {
      cubit.update(
        widget.pet!.copyWith(
          name: _name.text,
          species: _species,
          breed: _breed.text,
          ageYears: age,
        ),
      );
    } else {
      cubit.add(
        name: _name.text,
        species: _species,
        breed: _breed.text,
        ageYears: age,
      );
    }
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final pet = widget.pet!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('Remove ${pet.name}?'),
        content: const Text('The profile is removed from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    context.read<PetsCubit>().remove(pet.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final preview = Pet(
      id: 'preview',
      name: _name.text.trim(),
      species: _species,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    PetAvatar(pet: preview, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SheetHeaderText(
                        title: _editing ? 'Edit pet' : 'Add a pet',
                        subtitle: 'Saved on this device only',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                TextFormField(
                  key: const Key('pet-name'),
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: Pet.validateName,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in Species.values)
                      ChoiceChip(
                        avatar: Icon(
                          speciesIcon(s),
                          size: 16,
                          color: speciesColor(s),
                        ),
                        label: Text(s.label),
                        selected: _species == s,
                        onSelected: (_) => setState(() => _species = s),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        key: const Key('pet-breed'),
                        controller: _breed,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Breed (optional)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        key: const Key('pet-age'),
                        controller: _age,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
                          LengthLimitingTextInputFormatter(2),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Age (yrs)',
                        ),
                        validator: Pet.validateAge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('pet-save'),
                  onPressed: _save,
                  child: Text(_editing ? 'Save changes' : 'Add pet'),
                ),
                if (_editing) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _delete,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.danger,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Remove pet'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SheetHeaderText extends StatelessWidget {
  const SheetHeaderText({required this.title, this.subtitle, super.key});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
          ),
      ],
    );
  }
}
