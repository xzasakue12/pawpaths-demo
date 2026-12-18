import 'package:get_it/get_it.dart';

import '../../features/pets/bloc/pets_cubit.dart';
import '../../features/tracking/bloc/tracking_bloc.dart';
import '../../features/tracking/data/location_source.dart';
import '../../features/tracking/data/simulated_location_source.dart';

final GetIt getIt = GetIt.instance;

/// Runtime switches. Tests turn map tiles off so they never hit the network.
class AppConfig {
  const AppConfig({this.showMapTiles = true});
  final bool showMapTiles;
}

void setupDependencies({
  LocationSource? locationOverride,
  bool showMapTiles = true,
}) {
  if (getIt.isRegistered<AppConfig>()) getIt.unregister<AppConfig>();
  if (getIt.isRegistered<LocationSource>()) getIt.unregister<LocationSource>();
  if (getIt.isRegistered<TrackingBloc>()) getIt.unregister<TrackingBloc>();
  if (getIt.isRegistered<PetsCubit>()) getIt.unregister<PetsCubit>();
  getIt
    ..registerSingleton<AppConfig>(AppConfig(showMapTiles: showMapTiles))
    ..registerLazySingleton<LocationSource>(
      () => locationOverride ?? SimulatedLocationSource(),
    )
    ..registerFactory<TrackingBloc>(
      () => TrackingBloc(source: getIt<LocationSource>()),
    )
    ..registerFactory<PetsCubit>(PetsCubit.new);
}
