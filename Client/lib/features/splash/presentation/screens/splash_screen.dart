import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/providers/auth_state_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  late VideoPlayerController _videoController;
  bool _isVideoInitialized = false;
  bool _isAppInitialized = false;
  bool _didTransition = false;
  Timer? _safetyTimer;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
    _initApp();
  }

  Future<void> _initializeVideo() async {
    _videoController = VideoPlayerController.asset(
      'assets/Create_a_second_vertical_ani.mp4',
    );

    try {
      await _videoController.initialize();
      if (!mounted) return;
      setState(() {
        _isVideoInitialized = true;
      });
      await _videoController.play();
      _videoController.addListener(_videoListener);
    } catch (e) {
      debugPrint('Error initializing splash video: $e');
      // If video initialization fails, immediately mark video as complete
      _isVideoInitialized = false;
      _handleTransitionTrigger();
    }

    // Fallback safety timer of 5 seconds
    _safetyTimer = Timer(const Duration(seconds: 5), () {
      _handleTransitionTrigger();
    });
  }

  void _videoListener() {
    if (!mounted) return;
    final position = _videoController.value.position;
    final duration = _videoController.value.duration;
    
    // Check if the video has finished playing
    if (position >= duration && duration > Duration.zero) {
      _handleTransitionTrigger();
    }
  }

  Future<void> _initApp() async {
    try {
      // Start session restoration
      await ref.read(authStateProvider.notifier).restoreSession();
      
      // Trigger background profile sync if authenticated
      if (ref.read(authStateProvider).isAuthenticated) {
        await ref.read(authStateProvider.notifier).syncProfile();
      }
    } catch (e) {
      debugPrint('Error restoring session: $e');
      await ref.read(authStateProvider.notifier).logout();
    } finally {
      if (mounted) {
        setState(() {
          _isAppInitialized = true;
        });
        _handleTransitionTrigger();
      }
    }
  }

  void _handleTransitionTrigger() {
    // We transition if:
    // 1. The session is restored (_isAppInitialized is true) AND
    // 2. Either the video finished (which sets off this check) OR video initialization failed.
    // Plus a safety guard to ensure we only transition once.
    if (_didTransition) return;
    if (!_isAppInitialized) return;

    final isVideoFinishedOrFailed = !_isVideoInitialized ||
        (_videoController.value.position >= _videoController.value.duration);

    if (isVideoFinishedOrFailed) {
      _didTransition = true;
      _safetyTimer?.cancel();
      
      final isAuthenticated = ref.read(authStateProvider).isAuthenticated;
      context.go(isAuthenticated ? AppRoutes.dashboard : AppRoutes.roleSelection);
    }
  }

  @override
  void dispose() {
    _safetyTimer?.cancel();
    _videoController.removeListener(_videoListener);
    _videoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      body: Center(
        child: _isVideoInitialized
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _videoController.value.size.width,
                    height: _videoController.value.size.height,
                    child: VideoPlayer(_videoController),
                  ),
                ),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
