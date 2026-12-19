import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// The same saved profile image and offline fallback on every entry screen.
class ProfileAvatar extends StatelessWidget {
  final String? url;
  final double size;
  const ProfileAvatar({super.key, this.url, this.size = 86});

  @override
  Widget build(BuildContext context) {
    Widget fallback() => LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxWidth / 244;
        return Stack(
          children: [
            Positioned(
              left: -75 * scale,
              top: -346 * scale,
              width: 393 * scale,
              height: 852 * scale,
              child: Image.asset(
                'assets/images/profile_avatar.png',
                fit: BoxFit.fill,
              ),
            ),
          ],
        );
      },
    );
    final source = url?.trim() ?? '';
    final path = Uri.tryParse(source)?.path.toLowerCase() ?? '';
    final backendDefault =
        path == '/media/defaults/profile.png' ||
        path.endsWith('/default_image.png');
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: source.isEmpty || source == 'null' || backendDefault
            ? fallback()
            : CachedNetworkImage(
                imageUrl: source,
                fit: BoxFit.cover,
                placeholder: (_, _) => fallback(),
                errorWidget: (_, _, _) => fallback(),
              ),
      ),
    );
  }
}
