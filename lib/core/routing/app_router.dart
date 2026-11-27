import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/models.dart';
import '../../features/airpool/airpool_create_screen.dart';
import '../../features/airpool/airpool_details_screen.dart';
import '../../features/airpool/airpool_find_screen.dart';
import '../../features/airpool/airpool_home_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/profile_setup_screen.dart';
import '../../features/auth/profile_success_screen.dart';
import '../../features/buddies/buddies_screen.dart';
import '../../features/buddies/buddy_details_screen.dart';
import '../../features/buddies/buddy_group_create_screen.dart';
import '../../features/buddies/buddy_post_screen.dart';
import '../../features/buddies/my_buddies_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/chat/chats_screen.dart';
import '../../features/exchange/exchange_create_screen.dart';
import '../../features/exchange/exchange_details_screen.dart';
import '../../features/exchange/exchange_home_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/groups/group_details_screen.dart';
import '../../features/groups/my_groups_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/plans/my_plans_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/settings/edit_profile_screen.dart';
import '../../features/settings/emergency_contact_screen.dart';
import '../../features/settings/help_screen.dart';
import '../../features/settings/legal_screens.dart';
import '../../features/settings/payment_methods_screen.dart';
import '../../features/settings/saved_places_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/train/train_create_screen.dart';
import '../../features/train/train_friend_details_screen.dart';
import '../../features/train/train_home_screen.dart';
import '../../state/session_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const profileSetup = '/profile-setup';
  static const profileSuccess = '/profile-success';

  static const home = '/home';
  static const plans = '/plans';
  static const explore = '/explore';
  static const profile = '/profile';

  static const notifications = '/notifications';
  static const chat = '/chat';
  static const chats = '/chats';

  static const airpool = '/airpool';
  static const airpoolCreate = '/airpool/create';
  static const airpoolFind = '/airpool/find';

  static const buddies = '/buddies';
  static const buddyPost = '/buddies/post';
  static const buddyGroupCreate = '/buddies/create';
  static const myBuddies = '/my-buddies';
  static const myGroups = '/my-groups';

  static const train = '/train';
  static const trainCreate = '/train/create';

  static const exchange = '/exchange';
  static const exchangeCreate = '/exchange/create';

  static const editProfile = '/profile/edit';
  static const settings = '/settings';
  static const savedPlaces = '/saved-places';
  static const paymentMethods = '/payment-methods';
  static const emergencyContact = '/emergency-contact';
  static const help = '/help';
  static const terms = '/terms';
  static const privacy = '/privacy';
  static const about = '/about';

  static String conversation(String id) => '/chat/$id';
  static String airpoolDetails(String id) => '/airpool/$id';
  static String buddyDetails(String id) => '/buddy/$id';
  static String groupDetails(String id) => '/group/$id';
  static String trainFriendDetails(String id) => '/train/friend/$id';
  static String exchangeDetails(String id) => '/exchange/$id';
}

GoRouter buildAppRouter(SessionController session) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: session,
    debugLogDiagnostics: false,
    redirect: (context, state) => _redirect(session, state),
    errorBuilder: (context, state) => const _RouteErrorScreen(),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.profileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.profileSuccess,
        builder: (context, state) => const ProfileSuccessScreen(),
      ),
      GoRoute(
        path: AppRoutes.chats,
        builder: (context, state) => const ChatsScreen(),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) => ChatScreen(
          conversationId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.airpool,
        builder: (context, state) => const AirpoolHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.airpoolCreate,
        builder: (context, state) => const AirpoolCreateScreen(),
      ),
      GoRoute(
        path: AppRoutes.airpoolFind,
        builder: (context, state) => const AirpoolFindScreen(),
      ),
      GoRoute(
        path: '/airpool/:id',
        builder: (context, state) => AirpoolDetailsScreen(
          requestId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.buddies,
        builder: (context, state) => const BuddiesScreen(),
      ),
      GoRoute(
        path: AppRoutes.buddyPost,
        builder: (context, state) => const BuddyPostScreen(),
      ),
      GoRoute(
        path: AppRoutes.buddyGroupCreate,
        builder: (context, state) => const BuddyGroupCreateScreen(),
      ),
      GoRoute(
        path: '/buddy/:id',
        builder: (context, state) => BuddyDetailsScreen(
          buddyId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.myBuddies,
        builder: (context, state) => const MyBuddiesScreen(),
      ),
      GoRoute(
        path: AppRoutes.myGroups,
        builder: (context, state) => const MyGroupsScreen(),
      ),
      GoRoute(
        path: '/group/:id',
        builder: (context, state) => GroupDetailsScreen(
          groupId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.train,
        builder: (context, state) => const TrainHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.trainCreate,
        builder: (context, state) => const TrainCreateScreen(),
      ),
      GoRoute(
        path: '/train/friend/:id',
        builder: (context, state) => TrainFriendDetailsScreen(
          friendId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.exchange,
        builder: (context, state) => const ExchangeHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.exchangeCreate,
        builder: (context, state) => const ExchangeCreateScreen(),
      ),
      GoRoute(
        path: '/exchange/:id',
        builder: (context, state) => ExchangeDetailsScreen(
          requestId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.savedPlaces,
        builder: (context, state) => const SavedPlacesScreen(),
      ),
      GoRoute(
        path: AppRoutes.paymentMethods,
        builder: (context, state) => const PaymentMethodsScreen(),
      ),
      GoRoute(
        path: AppRoutes.emergencyContact,
        builder: (context, state) => const EmergencyContactScreen(),
      ),
      GoRoute(
        path: AppRoutes.help,
        builder: (context, state) => const HelpScreen(),
      ),
      GoRoute(
        path: AppRoutes.terms,
        builder: (context, state) => const TermsScreen(),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        builder: (context, state) => const PrivacyScreen(),
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const AboutScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.plans,
                builder: (context, state) => const MyPlansScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

String? _redirect(SessionController session, GoRouterState state) {
  final location = state.matchedLocation;
  if (location == AppRoutes.splash) return null;

  final status = session.status;
  final onAuth = location == AppRoutes.login;
  final onProfileSetup = location == AppRoutes.profileSetup;
  final onProfileSuccess = location == AppRoutes.profileSuccess;

  switch (status) {
    case AuthStatus.loggedOut:
      return onAuth ? null : AppRoutes.login;
    case AuthStatus.needsProfile:
      return onProfileSetup ? null : AppRoutes.profileSetup;
    case AuthStatus.ready:
      if (onAuth || onProfileSetup) return AppRoutes.home;
      // The success screen stays visible until the traveller continues.
      if (onProfileSuccess) return null;
      return null;
  }
}

class _RouteErrorScreen extends StatelessWidget {
  const _RouteErrorScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.explore_off_rounded,
                  size: 46,
                  color: AppColors.orange,
                ),
                const SizedBox(height: 18),
                Text('This road ends here', style: AppTextStyles.h2),
                const SizedBox(height: 8),
                Text(
                  'The screen you are looking for is not available.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go(AppRoutes.home),
                  child: const Text('Back to home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
