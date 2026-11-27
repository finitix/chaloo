import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'buttons.dart';

class ChalooPage extends StatelessWidget {
  final Widget child;
  final Widget? bottomBar;
  final EdgeInsetsGeometry? padding;
  final bool safeTop;
  final bool resizeToAvoidBottomInset;
  final bool glow;

  const ChalooPage({
    super.key,
    required this.child,
    this.bottomBar,
    this.padding,
    this.safeTop = true,
    this.resizeToAvoidBottomInset = true,
    this.glow = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: bottomBar,
      body: DecoratedBox(
        decoration: glow
            ? BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.85, -1.05),
                  radius: 1.15,
                  colors: [
                    AppColors.orange.withValues(alpha: 0.075),
                    AppColors.background.withValues(alpha: 0),
                  ],
                ),
              )
            : const BoxDecoration(color: AppColors.background),
        child: SafeArea(
          top: safeTop,
          bottom: false,
          child: padding == null
              ? child
              : Padding(padding: padding!, child: child),
        ),
      ),
    );
  }
}

class ChalooAppBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;
  final Widget? leading;

  const ChalooAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showBack = true,
    this.leading,
  });

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          if (leading != null)
            leading!
          else if (showBack)
            CircleIconButton(
              icon: Icons.arrow_back_rounded,
              onPressed: () => _back(context),
              filled: true,
            ),
          if (leading != null || showBack) const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h3,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class PageHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? eyebrow;
  final EdgeInsetsGeometry padding;

  const PageHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.padding = const EdgeInsets.fromLTRB(20, 6, 20, 16),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (eyebrow != null) ...[
            Text(
              eyebrow!.toUpperCase(),
              style: AppTextStyles.label.copyWith(color: AppColors.orange),
            ),
            const SizedBox(height: 6),
          ],
          Text(title, style: AppTextStyles.h2),
          if (subtitle != null) ...[
            const SizedBox(height: 7),
            Text(subtitle!, style: AppTextStyles.body),
          ],
        ],
      ),
    );
  }
}

class AppDivider extends StatelessWidget {
  final double vertical;

  const AppDivider({super.key, this.vertical = 16});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: vertical),
      child: const Divider(height: 1),
    );
  }
}
