import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/routing/scaffold_with_nav_bar.dart';
import 'home_provider.dart';

/// Placeholder home screen for MedMantra.
///
/// Displays the app name and a button to ping the backend /health endpoint.
/// Replace with a real dashboard in a future feature phase.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final healthState = ref.watch(homeNotifierProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => rootScaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('MedMantra'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Logo / branding ────────────────────────────────────────
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colorScheme.primary,
                          colorScheme.secondary,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.primary.withOpacity(0.35),
                          blurRadius: 24,
                          spreadRadius: 2,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.local_pharmacy_rounded,
                      size: 52,
                      color: colorScheme.onPrimary,
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // ── App name ──────────────────────────────────────────────
                Text(
                  kAppName,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    foreground: Paint()
                      ..shader = LinearGradient(
                        colors: [
                          colorScheme.primary,
                          colorScheme.secondary,
                        ],
                      ).createShader(const Rect.fromLTWH(0, 0, 220, 60)),
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Pharmacy Management System',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.55),
                    letterSpacing: 0.3,
                  ),
                ),

                const SizedBox(height: 48),

                // ── Health ping card ──────────────────────────────────────
                _HealthCard(state: healthState),

                const SizedBox(height: 24),

                // ── Ping button ───────────────────────────────────────────
                FilledButton.icon(
                  onPressed: healthState is HealthLoading
                      ? null
                      : () => ref
                          .read(homeNotifierProvider.notifier)
                          .pingHealth(),
                  icon: const Icon(Icons.wifi_tethering_rounded),
                  label: Text(
                    healthState is HealthLoading ? 'Pinging…' : 'Ping Backend',
                  ),
                ),

                const SizedBox(height: 48),

                Text(
                  'v$kAppVersion — Scaffolding phase',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.35),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Health status card ────────────────────────────────────────────────────────

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.state});

  final HealthState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: switch (state) {
        HealthInitial() => _StatusTile(
            key: const ValueKey('initial'),
            icon: Icons.cloud_off_rounded,
            iconColor: colorScheme.outline,
            label: 'Not checked yet',
            sublabel: 'Tap "Ping Backend" to test the connection.',
          ),
        HealthLoading() => _StatusTile(
            key: const ValueKey('loading'),
            icon: Icons.sync_rounded,
            iconColor: colorScheme.primary,
            label: 'Connecting…',
            sublabel: 'Reaching out to the API.',
            trailing: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: colorScheme.primary,
              ),
            ),
          ),
        HealthSuccess(:final status, :final service) => _StatusTile(
            key: const ValueKey('success'),
            icon: Icons.check_circle_rounded,
            iconColor: Colors.green.shade400,
            label: '$service — $status',
            sublabel: 'Backend is reachable ✓',
          ),
        HealthError(:final message) => _StatusTile(
            key: const ValueKey('error'),
            icon: Icons.error_rounded,
            iconColor: colorScheme.error,
            label: 'Connection failed',
            sublabel: message,
          ),
      },
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.sublabel,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String sublabel;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withOpacity(0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sublabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.6),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      ),
    );
  }
}
