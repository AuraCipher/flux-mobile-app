import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../../../app/painters/login_background_painter.dart';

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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: true,
        body: CustomPaint(
          painter: const LoginBackgroundPainter(),
          child: SafeArea(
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
                        _LogoMark(),
                        const SizedBox(height: Spacing.xxl),
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Urbanist',
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFF5F5F5),
                            letterSpacing: -0.3,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: Spacing.sm),
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFFA8A8A8),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: Spacing.xl),
                        child,
                        if (bottomWidget != null) ...[
                          const SizedBox(height: Spacing.xl),
                          const Divider(
                            thickness: 0.5,
                            color: Color(0xFF262626),
                          ),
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
        child: const Text(
          'flux',
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 72,
            fontWeight: FontWeight.w800,
            color: Colors.white, // masked by gradient
            letterSpacing: -1,
            height: 1,
          ),
        ),
      ),
    );
  }
}
