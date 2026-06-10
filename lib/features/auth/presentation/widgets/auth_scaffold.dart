import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';

class AuthScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? bottomWidget;

  const AuthScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.bottomWidget,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: FluxColors.background,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            behavior: HitTestBehavior.opaque,
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: Spacing.screenPadding,
                  vertical: Spacing.xl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo — Instagram shows logo centered, no card
                      _LogoMark(),
                      const SizedBox(height: Spacing.xxl),

                      // Title
                      Text(
                        title,
                        style: theme.textTheme.headlineLarge?.copyWith(
                          color: FluxColors.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      if (subtitle != null) ...[
                        const SizedBox(height: Spacing.sm),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: FluxColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],

                      const SizedBox(height: Spacing.xl),

                      // Form content
                      child,

                      if (bottomWidget != null) ...[
                        const SizedBox(height: Spacing.xl),

                        // Instagram-style hairline divider before bottom link
                        const Divider(thickness: 0.5),
                        const SizedBox(height: Spacing.md),

                        bottomWidget!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: FluxColors.gradient,
        ).createShader(bounds),
        child: Text(
          'flux',
          style: GoogleFonts.orbitron(
            fontSize: 72,
            fontWeight: FontWeight.w700,
            color: Colors.white, // masked by gradient
            letterSpacing: -1,
            height: 1,
          ),
        ),
      ),
    );
  }
}