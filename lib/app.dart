import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/shell/showcase_shell.dart';
import 'core/theme/app_theme.dart';
import 'features/pets/bloc/pets_cubit.dart';
import 'features/tracking/bloc/tracking_bloc.dart';

class PawPathsApp extends StatefulWidget {
  const PawPathsApp({super.key});

  @override
  State<PawPathsApp> createState() => _PawPathsAppState();
}

class _PawPathsAppState extends State<PawPathsApp> {
  late final _router = createAppRouter();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TrackingBloc>(create: (_) => getIt<TrackingBloc>()),
        BlocProvider<PetsCubit>(create: (_) => getIt<PetsCubit>()),
      ],
      child: MaterialApp.router(
        title: 'PawPaths: GPS Pet Tracking Demo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        routerConfig: _router,
        // The whole app (pages, sheets, dialogs) renders inside the shell, so
        // on desktop everything stays inside the phone frame.
        builder: (context, child) => ShowcaseShell(child: child!),
      ),
    );
  }
}
