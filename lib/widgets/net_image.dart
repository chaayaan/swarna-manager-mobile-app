import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Rounded network image with a placeholder icon.
class NetImage extends StatelessWidget {
  final String? url;
  final double size;
  final double radius;
  final IconData placeholder;
  final BoxFit fit;

  const NetImage({
    super.key,
    required this.url,
    this.size = 56,
    this.radius = 12,
    this.placeholder = Icons.diamond_outlined,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final ph = Container(
      width: size,
      height: size,
      color: Colors.grey.shade100,
      child: Icon(placeholder, color: Colors.grey.shade400, size: size * 0.45),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (url == null || url!.isEmpty)
          ? ph
          : CachedNetworkImage(
              imageUrl: url!,
              width: size,
              height: size,
              fit: fit,
              placeholder: (_, _) => ph,
              errorWidget: (_, _, _) => ph,
            ),
    );
  }
}

/// Circle avatar from a URL, or initials.
class AvatarImage extends StatelessWidget {
  final String? url;
  final String initials;
  final double radius;

  const AvatarImage({super.key, this.url, required this.initials, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: scheme.primary.withValues(alpha: 0.15),
      child: Text(initials,
          style: TextStyle(
              color: scheme.primary, fontWeight: FontWeight.w700, fontSize: radius * 0.7)),
    );
    if (url == null || url!.isEmpty) return fallback;
    return CachedNetworkImage(
      imageUrl: url!,
      imageBuilder: (_, img) => CircleAvatar(radius: radius, backgroundImage: img),
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => fallback,
    );
  }
}
