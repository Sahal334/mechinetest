import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mechine_test/bloc/auth/auth_bloc.dart';
import 'package:mechine_test/bloc/auth/auth_event.dart';
import 'package:mechine_test/bloc/auth/auth_state.dart';
import 'package:mechine_test/bloc/category/category_bloc.dart';
import 'package:mechine_test/bloc/category/category_event.dart';
import 'package:mechine_test/bloc/sync/sync_bloc.dart';
import 'package:mechine_test/bloc/transaction/transaction_bloc.dart';
import 'package:mechine_test/bloc/transaction/transaction_event.dart';
import 'package:mechine_test/screen/main_screen.dart';
import 'package:mechine_test/screen/onboardig_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (context) => AuthBloc()..add(CheckAuthStatus()),
        ),
        BlocProvider<TransactionBloc>(
          create: (context) => TransactionBloc()..add(LoadRecentTransactions()),
        ),
        BlocProvider<CategoryBloc>(
          create: (context) => CategoryBloc()..add(LoadCategories()),
        ),
        BlocProvider<SyncBloc>(create: (context) => SyncBloc()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: Colors.black),
        title: 'Mechine Test',
        home: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            if (state is Authenticated) {
              return const MainScreen();
            }
            return const OnboardingScreen();
          },
        ),
      ),
    );
  }
}
