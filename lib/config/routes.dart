import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/tree/tree_view_screen.dart';
import '../screens/tree/member_detail_screen.dart';
import '../screens/tree/add_member_screen.dart';
import '../screens/photos/photo_gallery_screen.dart';
import '../screens/photos/photo_detail_screen.dart';
import '../screens/settings/permissions_screen.dart';
import '../screens/settings/profile_screen.dart';

GoRouter createRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final loggedIn = authProvider.isLoggedIn;
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (!loggedIn && !isAuthRoute) return '/login';
      if (loggedIn && isAuthRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/tree',
        builder: (context, state) => const TreeViewScreen(),
        routes: [
          GoRoute(
            path: 'member/:memberId',
            builder: (context, state) => MemberDetailScreen(
              memberId: state.pathParameters['memberId']!,
            ),
          ),
          GoRoute(
            path: 'add-member',
            builder: (context, state) {
              final parentId = state.uri.queryParameters['parentId'];
              final relationship = state.uri.queryParameters['relationship'];
              return AddMemberScreen(
                parentId: parentId,
                relationship: relationship,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/photos',
        builder: (context, state) => const PhotoGalleryScreen(),
      ),
      GoRoute(
        path: '/photos/:photoId',
        builder: (context, state) => PhotoDetailScreen(
          photoId: state.pathParameters['photoId']!,
        ),
      ),
      GoRoute(
        path: '/permissions',
        builder: (context, state) => const PermissionsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
}
