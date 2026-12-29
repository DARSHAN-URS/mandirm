import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/bloc/auth_state.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  Timer? _authTimer;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOut,
      ),
    );

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _animController.forward();

    // Check authentication after splash delay
    _authTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) {
        context.read<AuthBloc>().add(const CheckAuthStatusEvent());
      }
    });
  }

  void _handleNavigation(AuthState state) {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    if (state is AuthAuthenticated) {
      context.go('/home');
    } else if (state is AuthProfileRequired) {
      context.go('/profile-setup');
    } else if (state is AuthUnauthenticated || state is AuthError) {
      context.go('/login');
    }
  }

  void _onSkipTap() {
    if (_hasNavigated || !mounted) return;
    final currentState = context.read<AuthBloc>().state;
    if (currentState is AuthAuthenticated) {
      _handleNavigation(currentState);
    } else {
      _hasNavigated = true;
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _authTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          _handleNavigation(state);
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          body: GestureDetector(
            onTap: _onSkipTap,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFE680),
                    Colors.white,
                    Colors.white,
                    Color(0xFFFFE680),
                  ],
                  stops: [0.0, 0.16, 0.84, 1.0],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Mandirm Splash Artwork (edge-to-edge, never crops icons on tall screens)
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final aspect = constraints.maxWidth / (constraints.maxHeight > 0 ? constraints.maxHeight : 1);
                        return Image.asset(
                          AppConstants.splashBackgroundAsset,
                          width: double.infinity,
                          height: double.infinity,
                          fit: aspect < 0.45 ? BoxFit.contain : BoxFit.cover,
                          alignment: Alignment.center,
                          gaplessPlayback: true,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (context, error, stackTrace) {
                      // Fallback in case asset cannot be loaded
                      return Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFE5A638),
                              Color(0xFF8B2510),
                              Color(0xFF1E0703),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            AppConstants.appName,
                            style: TextStyle(fontFamily: 'Headway', 
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade200,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                      },
                    ),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}
