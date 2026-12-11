import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/background_sync.dart';
import 'package:mobile/core/utils/sync_lifecycle_handler.dart';
import 'package:mobile/features/authentication/bloc/login/login_cubit.dart';
import 'package:mobile/features/authentication/bloc/logout/logout_cubit.dart';
import 'package:mobile/features/authentication/bloc/session/session_cubit.dart';
import 'package:mobile/features/authentication/bloc/session/session_state.dart';
import 'package:mobile/features/deliveries/repository/deliveries_repository.dart';

import 'injection_container.dart';
import 'features/authentication/screens/login_screen.dart';
import 'features/deliveries/screens/deliveries_home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  setupDependencies();

  if (Platform.isAndroid) {
    await initializeBackgroundSync();
  }

  sl<DeliveriesRepository>().startAutoSync();
  sl<DeliveriesRepository>().syncPendingOperations();

  runApp(SyncLifecycleHandler(child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<SessionCubit>()..restoreSession()),
        BlocProvider(create: (_) => sl<LogoutCubit>()),
        BlocProvider(create: (_) => sl<LoginCubit>()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Amaanah Delivery',
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal), useMaterial3: true),
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, state) {
        switch (state.status) {
          case SessionStatus.initial:
          case SessionStatus.loading:
            return const Scaffold(body: Center(child: CircularProgressIndicator()));

          case SessionStatus.authenticated:
            return const DeliveriesHomeScreen();

          case SessionStatus.unauthenticated:
            return const LoginScreen();
        }
      },
    );
  }
}
