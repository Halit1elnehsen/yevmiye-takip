import 'package:flutter/material.dart';
import 'package:yevmiye_takip/theme/app_theme.dart';

/// A short branded first frame while saved app settings and records settle.
class StartupScreen extends StatelessWidget {
  const StartupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.82, end: 1),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          builder: (context, scale, child) => Opacity(
            opacity: ((scale - 0.82) / 0.18).clamp(0, 1),
            child: Transform.scale(scale: scale, child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: AppTheme.accent.withValues(alpha: dark ? 0.75 : 0.4),
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset('assets/icon.png', fit: BoxFit.cover),
              ),
              const SizedBox(height: 24),
              Text(
                'Yevmiye Takip',
                style: TextStyle(
                  color: AppTheme.textLight,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 78,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    backgroundColor: AppTheme.surface,
                    valueColor: AlwaysStoppedAnimation(AppTheme.accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
