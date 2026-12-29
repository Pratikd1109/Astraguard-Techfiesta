import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

enum AppBadgeTone { success, warning, error, info, neutral }

/// Slow-moving blurred gradient blobs background using CustomPainter.
/// Respects reduced motion.
class AnimatedGradientBackground extends StatefulWidget {
  const AnimatedGradientBackground({
    super.key,
    required this.child,
    this.strong = false,
  });

  final Widget child;
  final bool strong;

  @override
  State<AnimatedGradientBackground> createState() =>
      _AnimatedGradientBackgroundState();
}

class _AnimatedGradientBackgroundState extends State<AnimatedGradientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = context.reduceMotion;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = context.colorScheme.surface;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (reduceMotion)
          CustomPaint(
            painter: _BlurredBlobsPainter(
              progress: 0.35,
              strong: widget.strong,
              isDark: isDark,
              surface: surface,
            ),
          )
        else
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _BlurredBlobsPainter(
                  progress: _controller.value,
                  strong: widget.strong,
                  isDark: isDark,
                  surface: surface,
                ),
              );
            },
          ),
        widget.child,
      ],
    );
  }
}

class _BlurredBlobsPainter extends CustomPainter {
  const _BlurredBlobsPainter({
    required this.progress,
    required this.strong,
    required this.isDark,
    required this.surface,
  });

  final double progress;
  final bool strong;
  final bool isDark;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = surface);

    final angle = progress * math.pi * 2;
    final blobAlpha1 = strong ? (isDark ? 0.45 : 0.32) : (isDark ? 0.16 : 0.10);
    final blobAlpha2 = strong ? (isDark ? 0.40 : 0.28) : (isDark ? 0.14 : 0.08);
    final blobAlpha3 = strong ? (isDark ? 0.28 : 0.22) : (isDark ? 0.10 : 0.06);

    final blur1 = Paint()
      ..color = AppFintechColors.navy.withValues(alpha: blobAlpha1)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 72);

    final blur2 = Paint()
      ..color = AppFintechColors.electricBlue.withValues(alpha: blobAlpha2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80);

    final blur3 = Paint()
      ..color = AppFintechColors.teal.withValues(alpha: blobAlpha3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 68);

    final c1 = Offset(
      size.width * (0.2 + 0.12 * math.sin(angle)),
      size.height * (0.14 + 0.06 * math.cos(angle)),
    );
    final c2 = Offset(
      size.width * (0.82 - 0.12 * math.cos(angle)),
      size.height * (0.22 + 0.08 * math.sin(angle)),
    );
    final c3 = Offset(
      size.width * (0.55 + 0.15 * math.sin(angle * 0.7)),
      size.height * (strong ? 0.42 : 0.72),
    );

    canvas.drawCircle(c1, size.width * 0.42, blur1);
    canvas.drawCircle(c2, size.width * 0.38, blur2);
    canvas.drawCircle(c3, size.width * 0.34, blur3);
  }

  @override
  bool shouldRepaint(covariant _BlurredBlobsPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strong != strong ||
        oldDelegate.isDark != isDark ||
        oldDelegate.surface != surface;
  }
}

/// Tactile press scale + light haptic feedback.
class AppPressEffect extends StatefulWidget {
  const AppPressEffect({
    super.key,
    required this.child,
    this.onTap,
  });

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<AppPressEffect> createState() => _AppPressEffectState();
}

class _AppPressEffectState extends State<AppPressEffect> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = context.reduceMotion;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = false),
      onTapCancel: widget.onTap == null
          ? null
          : () => setState(() => _pressed = false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Staggered fade + slide-up entrance powered by flutter_animate.
class AppStaggeredEntrance extends StatelessWidget {
  const AppStaggeredEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
  });

  final Widget child;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) return child;
    return child
        .animate(delay: Duration(milliseconds: delayMs))
        .fadeIn(duration: 340.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.08, end: 0, duration: 340.ms, curve: Curves.easeOutCubic);
  }
}

/// Shimmer loading placeholder respecting reduced motion.
class AppShimmerBox extends StatelessWidget {
  const AppShimmerBox({
    super.key,
    this.height = 72,
    this.width = double.infinity,
    this.borderRadius = AppRadius.card,
  });

  final double height;
  final double width;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final box = Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: borderRadius,
      ),
    );

    if (context.reduceMotion) return box;
    return box
        .animate(onPlay: (controller) => controller.repeat())
        .shimmer(
          duration: 1200.ms,
          color: colorScheme.surfaceContainerLowest.withValues(alpha: 0.7),
        );
  }
}

/// Smooth fintech page transition respecting reduced motion.
Route<T> appPageRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.05, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Pulsing shield-scan indicator while backend evaluates fraud signals.
class AppShieldScanAnimation extends StatelessWidget {
  const AppShieldScanAnimation({
    super.key,
    this.label = 'Verifying security & risk patterns...',
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final reduceMotion = context.reduceMotion;

    final shieldIcon = Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        gradient: AppFintechColors.heroGradient,
        shape: BoxShape.circle,
        boxShadow: AppFintechColors.heroShadow(context),
      ),
      child: const Icon(
        Icons.shield_rounded,
        size: 36,
        color: Colors.white,
      ),
    );

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reduceMotion)
            shieldIcon
          else
            shieldIcon
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                  begin: const Offset(0.95, 0.95),
                  end: const Offset(1.07, 1.07),
                  duration: 850.ms,
                  curve: Curves.easeInOut,
                )
                .shimmer(
                  duration: 1300.ms,
                  color: AppFintechColors.teal.withValues(alpha: 0.45),
                ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Analyzing device, location & behavioural signals',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Frosted glass card for overlapping auth forms.
class AppGlassCard extends StatelessWidget {
  const AppGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: AppRadius.card,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer.withValues(
              alpha: isDark ? 0.84 : 0.92,
            ),
            borderRadius: AppRadius.card,
            border: Border.all(
              color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.7),
            ),
            boxShadow: AppFintechColors.softShadow(context),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Consistent section header following the 8dp grid.
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: context.textTheme.titleMedium,
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Fintech rounded card (radius 20) with soft layered shadow and press scale.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.semanticLabel,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    final inner = Container(
      decoration: BoxDecoration(
        color: color ?? colorScheme.surfaceContainer,
        borderRadius: AppRadius.card,
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: AppFintechColors.softShadow(context),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: child,
      ),
    );

    final widget = onTap != null
        ? AppPressEffect(onTap: onTap, child: inner)
        : inner;

    if (semanticLabel != null) {
      return Semantics(
        label: semanticLabel,
        button: onTap != null,
        child: widget,
      );
    }
    return widget;
  }
}

/// Full-width gradient CTA button with clear enabled/disabled states, haptics & loading.
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final enabled = !isLoading && onPressed != null;

    final buttonBody = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: 52,
      decoration: BoxDecoration(
        gradient: enabled ? AppFintechColors.buttonGradient : null,
        color: enabled ? null : colorScheme.surfaceContainerHigh,
        borderRadius: AppRadius.button,
        boxShadow: enabled ? AppFintechColors.heroShadow(context) : null,
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: isLoading
              ? SizedBox(
                  key: const ValueKey('loading'),
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: colorScheme.primary,
                  ),
                )
              : Row(
                  key: const ValueKey('label'),
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(
                        icon,
                        size: 20,
                        color: enabled
                            ? Colors.white
                            : colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: enabled
                              ? Colors.white
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: enabled
          ? AppPressEffect(onTap: onPressed, child: buttonBody)
          : buttonBody,
    );
  }
}

/// Pill status badge with high-contrast semantic colors.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final status = context.statusColors;

    final (Color fg, Color bg) = switch (tone) {
      AppBadgeTone.success => (
          status.onSuccessContainer,
          status.successContainer,
        ),
      AppBadgeTone.warning => (
          status.onWarningContainer,
          status.warningContainer,
        ),
      AppBadgeTone.error => (
          colorScheme.onErrorContainer,
          colorScheme.errorContainer,
        ),
      AppBadgeTone.info => (
          status.onInfoContainer,
          status.infoContainer,
        ),
      AppBadgeTone.neutral => (
          colorScheme.onSurfaceVariant,
          colorScheme.surfaceContainerLow,
        ),
    };

    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.chip,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: AppSpacing.xxs),
            ],
            Text(
              label,
              style: context.textTheme.labelMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable state view for empty, error, and loading states.
class AppStateView extends StatelessWidget {
  const AppStateView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final fg = isError ? colorScheme.error : colorScheme.onSurfaceVariant;
    final bg = isError
        ? colorScheme.errorContainer
        : colorScheme.surfaceContainerLow;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: fg),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.textTheme.titleMedium,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Key-value row that wraps cleanly under large text scaling.
class AppInfoRow extends StatelessWidget {
  const AppInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: context.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: context.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: valueColor ?? colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
