import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:junubullion/routes/app_routes.dart';
import 'package:junubullion/services/app_bootstrap.dart';
import 'package:junubullion/services/session_manager.dart';
import 'package:video_player/video_player.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  VideoPlayerController? _videoController;

  bool _hasNavigated = false;

  Timer? _initializationTimer; // video never initialized
  Timer? _fallbackTimer; // video never completed
  Timer? _stallTimer; // video initialized but not advancing

  @override
  void initState() {
    super.initState();

    // Fallback if video initialization gets stuck.
    _initializationTimer = Timer(const Duration(seconds: 4), () {
      if (_hasNavigated) return;
      final v = _videoController;
      if (v == null || !v.value.isInitialized) {
        log('Video initialization timeout');
        _navigateOnce();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasNavigated) return;
      _initializeVideo();
    });
  }

  Future<void> _initializeVideo() async {
    final video = VideoPlayerController.asset(
      'assets/logo/video.mp4',
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _videoController = video;

    try {
      await video.initialize();

      if (!mounted || _hasNavigated) return;

      _initializationTimer?.cancel();

      await video.setLooping(false);
      video.addListener(_videoListener);

      // Show the video surface right away (don't wait for play()).
      setState(() {});

      // Don't await play(): on some devices it returns late.
      video.play();

      // Fallback if playback freezes or completion is not detected.
      _fallbackTimer = Timer(
        video.value.duration + const Duration(seconds: 2),
        () {
          if (!_hasNavigated) {
            log('Video fallback timer triggered');
            _navigateOnce();
          }
        },
      );

      // Watchdog: initialized, but the decoder never started advancing.
      _stallTimer = Timer(const Duration(seconds: 2), () {
        if (_hasNavigated) return;
        if (video.value.position == Duration.zero) {
          log('Video not advancing, skipping');
          _navigateOnce();
        }
      });

      log('Video duration: ${video.value.duration}');
    } catch (e) {
      log('Splash video error: $e');
      _navigateOnce();
    }
  }

  void _videoListener() {
    final video = _videoController;
    if (video == null || !video.value.isInitialized || _hasNavigated) return;

    final value = video.value;

    if (value.hasError) {
      log('Video playback error: ${value.errorDescription}');
      _navigateOnce();
      return;
    }

    final duration = value.duration;
    final nearEnd =
        duration > Duration.zero &&
        value.position >= duration - const Duration(milliseconds: 150);

    if (value.isCompleted || nearEnd) {
      log('Splash video completed');
      _navigateOnce();
    }
  }

  void _navigateOnce() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    _initializationTimer?.cancel();
    _fallbackTimer?.cancel();
    _stallTimer?.cancel();

    checkLogin();
  }

  Future<void> checkLogin() async {
    var loggedIn = false;

    try {
      await AppBootstrap.ready.timeout(const Duration(seconds: 8));
      loggedIn = await SessionManager.isLoggedIn();
      log('Logged In: $loggedIn');
    } catch (e) {
      // Never leave the user stuck on the splash screen.
      log('Splash bootstrap error: $e');
    }

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      loggedIn ? AppRoutes.home : AppRoutes.login,
      (route) => false,
    );
  }

  @override
  void dispose() {
    _initializationTimer?.cancel();
    _fallbackTimer?.cancel();
    _stallTimer?.cancel();

    final video = _videoController;
    if (video != null) {
      video.removeListener(_videoListener);
      video.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = _videoController;
    final videoReady = video != null && video.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: videoReady
                ? FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: video.value.size.width,
                      height: video.value.size.height,
                      child: VideoPlayer(video),
                    ),
                  )
                : const ColoredBox(color: Colors.black),
          ),

          // Skip button at the bottom
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Center(
                  child: OutlinedButton(
                    onPressed: _navigateOnce,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.black45,
                      side: const BorderSide(color: Colors.white70),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: const Text(
                      'Skip',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
