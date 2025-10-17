import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/home/presentation/pages/main_page.dart';
import '../../features/expenses/presentation/pages/add_expense_page.dart';
import '../../features/expenses/presentation/pages/edit_expense_page.dart';
import '../../features/expenses/presentation/pages/expense_list_page.dart';
import '../../features/expenses/presentation/pages/expense_detail_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/privacy_policy_page.dart';
import '../../features/settings/presentation/pages/help_center_page.dart';
import '../../features/settings/presentation/pages/terms_of_service_page.dart';
import '../../features/analytics/presentation/pages/analytics_page.dart';

class AppRouter {
  static GoRouter createRouter(AuthBloc authBloc) {
    return GoRouter(
      initialLocation: '/splash',
      refreshListenable: GoRouterRefreshStream(authBloc.stream),
      redirect: (context, state) {
        final authState = authBloc.state;
        final isLoggedIn = authState is AuthAuthenticated;
        final isLoading = authState is AuthLoading;
        
        // Don't redirect during loading states to prevent interrupting operations
        if (isLoading) {
          return null;
        }
        
        // If user is not logged in and trying to access protected routes
        // if (!isLoggedIn &&
        //     !state.matchedLocation.startsWith('/login') &&
        //     !state.matchedLocation.startsWith('/register') &&
        //     state.matchedLocation != '/splash') {
        //   return '/login';
        // }
        //
        // // If user is logged in and trying to access auth routes
        // if (isLoggedIn &&
        //     (state.matchedLocation.startsWith('/login') ||
        //      state.matchedLocation.startsWith('/register') ||
        //      state.matchedLocation == '/splash')) {
        //   return '/home';
        // }
        
        return null;
      },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const MainPage(),
      ),
      GoRoute(
        path: '/add-expense',
        builder: (context, state) => const AddExpensePage(),
      ),
      GoRoute(
        path: '/edit-expense/:id',
        builder: (context, state) {
          final expenseId = state.pathParameters['id']!;
          return EditExpensePage(expenseId: expenseId);
        },
      ),
      GoRoute(
        path: '/expenses',
        builder: (context, state) => const ExpenseListPage(),
      ),
      GoRoute(
        path: '/expense/:id',
        builder: (context, state) {
          final expenseId = state.pathParameters['id']!;
          return ExpenseDetailPage(expenseId: expenseId);
        },
      ),
      GoRoute(
        path: '/analytics',
        builder: (context, state) => const AnalyticsPage(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/privacy-policy',
        builder: (context, state) => const PrivacyPolicyPage(),
      ),
      GoRoute(
        path: '/help-center',
        builder: (context, state) => const HelpCenterPage(),
      ),
      GoRoute(
        path: '/terms-of-service',
        builder: (context, state) => const TermsOfServicePage(),
      ),
    ],
    );
  }
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
      (dynamic _) => notifyListeners(),
    );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
