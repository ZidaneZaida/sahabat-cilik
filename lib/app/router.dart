import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/stage_tokens.dart';
import '../features/about/about_privacy_page.dart';
import '../features/child/episodes/episode_map_page.dart';
import '../features/child/help/help_page.dart';
import '../features/child/home/child_home_page.dart';
import '../features/child/onboarding/child_onboarding_page.dart';
import '../features/child/progress/child_progress_page.dart';
import '../features/child/settings/child_settings_page.dart';
import '../features/child/story_player/story_player_page.dart';
import '../features/garden/presentation/garden_page.dart';
import '../features/home/home_area_page.dart';
import '../features/landing/landing_page.dart';
import '../features/parent/parent_corner_page.dart';
import '../features/teacher/teacher_corner_page.dart';

/// Rute awal bawaan aplikasi yang mengarahkan pengguna langsung ke
/// [LandingPage] (`/`), dan dapat di-override secara terisolasi pada tes
/// regresi yang menguji layar tertentu seperti `/home`.
final appInitialLocationProvider = Provider<String>((ref) => '/');

/// Membangun halaman rute [CustomTransitionPage] bergaya referensi HTML
/// (`SlideTransition` masuk halus setara ~`50 px` dari kanan + `ScaleTransition`
/// `0.97 → 1.0` memakai kurva kenyal [kBouncy] berdurasi `500 ms`), dan
/// otomatis menjadi statis instan bila `MediaQuery.disableAnimationsOf` aktif.
CustomTransitionPage<void> _buildBouncyPage(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 500),
    reverseTransitionDuration: const Duration(milliseconds: 500),
    transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return pageChild;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: kBouncy,
        reverseCurve: Curves.easeInCubic,
      );
      final fade = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOut,
      );
      return FadeTransition(
        opacity: fade,
        child: SlideTransition(
          // Fraksi 0.055 setara ~50–60 px pada panggung 900–1100 px
          // (SlideTransition memakai rasio lebar widget, bukan piksel mentah).
          position: Tween<Offset>(
            begin: const Offset(0.055, 0.0),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
            child: pageChild,
          ),
        ),
      );
    },
  );
}

/// Konfigurasi navigasi deklaratif `go_router` (ADR-005) dengan [LandingPage]
/// sebagai pintu masuk utama pemisahan Mode Anak dan Mode Pendamping.
final appRouterProvider = Provider<GoRouter>((ref) {
  final initialLocation = ref.watch(appInitialLocationProvider);
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const LandingPage()),
      ),
      GoRoute(
        path: '/landing',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const LandingPage()),
      ),
      GoRoute(
        path: '/home',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const HomeAreaPage()),
      ),
      GoRoute(
        path: '/child/onboarding',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const ChildOnboardingPage()),
      ),
      GoRoute(
        path: '/child',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const ChildHomePage()),
      ),
      GoRoute(
        path: '/child/episodes',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const EpisodeMapPage()),
      ),
      GoRoute(
        path: '/child/play/:episodeId',
        pageBuilder: (context, state) {
          final episodeId = state.pathParameters['episodeId'] ?? 'ep01';
          final forceRestart = state.uri.queryParameters['restart'] == 'true';
          return _buildBouncyPage(
            state,
            StoryPlayerPage(
              episodeId: episodeId,
              forceRestart: forceRestart,
            ),
          );
        },
      ),
      GoRoute(
        path: '/child/progress',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const ChildProgressPage()),
      ),
      GoRoute(
        path: '/child/garden',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const GardenPage()),
      ),
      GoRoute(
        path: '/child/help',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const HelpPage()),
      ),
      GoRoute(
        path: '/child/settings',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const ChildSettingsPage()),
      ),
      GoRoute(
        path: '/teacher',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const TeacherCornerPage()),
      ),
      GoRoute(
        path: '/parent',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const ParentCornerPage()),
      ),
      GoRoute(
        path: '/about',
        pageBuilder: (context, state) =>
            _buildBouncyPage(state, const AboutPrivacyPage()),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Sahabat Cilik')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Halaman tidak ditemukan. Ayo kembali ke beranda utama.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Kembali ke Beranda'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
});
