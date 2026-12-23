import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/error_view.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(size: 120),
              const SizedBox(height: 20),
              Text('Swarna Manager',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Jewellery shop, simplified',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 32),
              if (auth.bootError == null)
                const SizedBox(
                    width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.6))
              else ...[
                SizedBox(
                  width: 320,
                  child: ErrorView(error: auth.bootError!, onRetry: auth.bootstrap, compact: true),
                ),
                TextButton(onPressed: () => auth.logout(), child: const Text('Log out')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The Swarna logo (gold crown + diamond "S") on a white rounded tile.
class AppLogo extends StatelessWidget {
  static const asset = 'assets/images/logo.png';

  final double size;
  const AppLogo({super.key, this.size = 88});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      // The image has its own ~15% transparent margin, so no extra padding.
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        semanticLabel: 'Swarna Manager logo',
      ),
    );
  }
}
