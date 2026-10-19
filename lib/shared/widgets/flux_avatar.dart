import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../app/colors.dart';

class FluxAvatar extends StatelessWidget {
  final String? imageUrl;
  final String fallbackLetter;
  final IconData? fallbackIcon;
  final double size;
  final bool showOnline;
  final bool isGradient;
  final bool showRing;
  final Color fallbackColor;
  final Color fallbackTextColor;
  final Color fallbackIconColor;

  const FluxAvatar({
    super.key,
    this.imageUrl,
    this.fallbackLetter = '',
    this.fallbackIcon,
    this.size = 44,
    this.showOnline = false,
    this.isGradient = true,
    this.showRing = true,
    this.fallbackColor = FluxColors.card,
    this.fallbackTextColor = FluxColors.textPrimary,
    this.fallbackIconColor = FluxColors.textDisabled,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Optional outer ring (gradient by default; neutral otherwise).
        if (showRing)
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isGradient
                  ? const LinearGradient(
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                      colors: FluxColors.gradient,
                    )
                  : null,
              color: isGradient ? null : FluxColors.card,
            ),
            padding: const EdgeInsets.all(2),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: FluxColors.background,
              ),
              padding: const EdgeInsets.all(2),
              child: ClipOval(
                child: imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: imageUrl!,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: fallbackColor,
                        alignment: Alignment.center,
                        child: fallbackIcon != null
                            ? Icon(
                                fallbackIcon,
                                color: fallbackIconColor,
                                size: size * 0.5,
                              )
                            : Text(
                                fallbackLetter.isEmpty
                                    ? '?'
                                    : fallbackLetter[0].toUpperCase(),
                                style: TextStyle(
                                  color: fallbackTextColor,
                                  fontSize: size * 0.35,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
              ),
            ),
          )
        else
          SizedBox(
            width: size,
            height: size,
            child: ClipOval(
              child: imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: imageUrl!,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: fallbackColor,
                      alignment: Alignment.center,
                      child: fallbackIcon != null
                          ? Icon(
                              fallbackIcon,
                              color: fallbackIconColor,
                              size: size * 0.5,
                            )
                          : Text(
                              fallbackLetter.isEmpty
                                  ? '?'
                                  : fallbackLetter[0].toUpperCase(),
                              style: TextStyle(
                                color: fallbackTextColor,
                                fontSize: size * 0.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
            ),
          ),

        // Online indicator
        if (showOnline)
          Positioned(
            bottom: 1,
            right: 1,
            child: Container(
              width: size * 0.25,
              height: size * 0.25,
              decoration: BoxDecoration(
                color: FluxColors.online,
                shape: BoxShape.circle,
                border: Border.all(
                  color: FluxColors.background,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }
}