import 'package:admin/features/authentication/bloc/logout/logout_cubit.dart';
import 'package:admin/features/dashboard/bloc/dashboard_cubit.dart';
import 'package:admin/features/dashboard/repository/dashboard_repository.dart';
import 'package:admin/features/dashboard/services/dashboard_service.dart';
import 'package:admin/features/households/bloc/household_cubit.dart';
import 'package:admin/features/households/repository/household_repository.dart';
import 'package:admin/features/households/services/household_service.dart';
import 'package:get_it/get_it.dart';
import 'core/network/api_client.dart';
import 'core/storage/secure_storage_service.dart';
import 'features/authentication/services/auth_service.dart';
import 'features/authentication/repository/auth_repository.dart';
import 'features/authentication/bloc/login/login_cubit.dart';
import 'features/authentication/bloc/session/session_cubit.dart';
import 'features/deliveries/services/deliveries_service.dart';
import 'features/deliveries/repository/deliveries_repository.dart';
import 'features/deliveries/bloc/deliveries_cubit.dart';
import 'features/staff/services/staff_service.dart';
import 'features/staff/repository/staff_repository.dart';
import 'features/staff/bloc/staff_cubit.dart';

final sl = GetIt.instance;

void setupDependencies() {
  sl.registerLazySingleton(() => SecureStorageService());
  sl.registerLazySingleton(() => ApiClient(sl()));
  sl.registerLazySingleton(() => AuthService(sl()));
  sl.registerLazySingleton(() => AuthRepository(sl(), sl()));
  sl.registerFactory(() => LoginCubit(sl()));
  sl.registerFactory(() => SessionCubit(sl()));
  sl.registerLazySingleton(() => DashboardService(sl()));
  sl.registerLazySingleton(() => DashboardRepository(sl()));
  sl.registerFactory(() => DashboardCubit(sl()));
  sl.registerLazySingleton(() => DeliveriesService(sl()));
  sl.registerLazySingleton(() => DeliveriesRepository(sl()));
  sl.registerFactory(() => DeliveriesCubit(sl()));
  sl.registerLazySingleton(() => StaffService(sl()));
  sl.registerLazySingleton(() => StaffRepository(sl()));
  sl.registerFactory(() => StaffCubit(sl()));
  sl.registerLazySingleton(() => HouseholdService(sl()));
  sl.registerLazySingleton(() => HouseholdRepository(sl()));
  sl.registerFactory(() => HouseholdCubit(sl()));
  sl.registerFactory(() => LogoutCubit(sl()));
}
