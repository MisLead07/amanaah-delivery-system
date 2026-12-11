import 'package:get_it/get_it.dart';
import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/features/authentication/bloc/login/login_cubit.dart';
import 'package:mobile/features/authentication/bloc/logout/logout_cubit.dart';
import 'package:mobile/features/authentication/bloc/session/session_cubit.dart';
import 'package:mobile/features/deliveries/bloc/delivery_completion/delivery_completion_cubit.dart';
import 'core/network/api_client.dart';
import 'core/storage/secure_storage_service.dart';
import 'features/authentication/services/auth_service.dart';
import 'features/authentication/repository/auth_repository.dart';
import 'features/deliveries/services/deliveries_service.dart';
import 'features/deliveries/repository/deliveries_repository.dart';
import 'features/deliveries/bloc/deliveries_home/deliveries_home_cubit.dart';
import 'features/deliveries/bloc/delivery_details/delivery_details_cubit.dart';

final sl = GetIt.instance;

void setupDependencies() {
  sl.registerLazySingleton(() => SecureStorageService());
  sl.registerLazySingleton(() => ApiClient(sl()));
  sl.registerLazySingleton(() => AuthService(sl()));
  sl.registerLazySingleton(() => AuthRepository(sl(), sl()));
  sl.registerFactory(() => LoginCubit(sl()));
  sl.registerFactory(() => LogoutCubit(sl()));
  sl.registerFactory(() => SessionCubit(sl()));
  sl.registerLazySingleton(() => DeliveriesService(sl()));
  sl.registerLazySingleton(() => DeliveriesRepository(sl(), sl()));
  sl.registerFactory(() => DeliveriesHomeCubit(sl()));
  sl.registerFactory(() => DeliveryDetailsCubit(sl()));
  sl.registerFactory(() => DeliveryCompletionCubit(sl()));
  sl.registerLazySingleton(() => AppDatabase());
}
