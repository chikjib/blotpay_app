import '../../../widgets/profile_avatar.dart';
import 'package:flutter/material.dart';
import 'package:blotpay/screens/AccountPage/live_chat_page.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../styles/colors.dart';
import '../../../models/User/user_model.dart';
import '../../../widgets/shimmer_loader.dart';

import 'dart:typed_data';
import 'package:image/image.dart' as img;

class TopBar extends StatelessWidget {
  final UserModel? user;

  const TopBar({super.key, this.user});

  String toSentenceCase(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  /// Load and automatically correct image orientation for both JPEG and PNG.
  Future<ImageProvider> loadFixedNetworkImage(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        final image = img.decodeImage(bytes);
        if (image == null) throw Exception("Could not decode image");

        img.Image oriented = image;
        final lowerUrl = url.toLowerCase();

        if (lowerUrl.endsWith('.jpg') || lowerUrl.endsWith('.jpeg')) {
          // ✅ Auto-fix EXIF orientation for JPEGs
          oriented = img.bakeOrientation(image);
        } else if (lowerUrl.endsWith('.png')) {
          // 🧠 Detect if PNG looks upside down
          if (_looksUpsideDown(image)) {
            oriented = img.flipVertical(image);
            debugPrint("🔄 PNG image flipped vertically (auto-detected)");
          }
        }

        // ✅ Re-encode properly
        final fixedBytes = lowerUrl.endsWith('.png')
            ? img.encodePng(oriented)
            : img.encodeJpg(oriented, quality: 95);

        return MemoryImage(Uint8List.fromList(fixedBytes));
      }
    } catch (e) {
      debugPrint("🧩 Image load error: $e");
    }

    // 🖼️ Fallback image if anything fails
    return const AssetImage('assets/images/profile_avatar.png');
  }

  /// Detects if an image looks upside down by comparing brightness of top and bottom halves.
  bool _looksUpsideDown(img.Image image) {
    final int width = image.width;
    final int height = image.height;
    final int sampleRows = (height * 0.15)
        .toInt(); // use 15% top & bottom slices

    double topBrightness = 0;
    double bottomBrightness = 0;

    for (int y = 0; y < sampleRows; y++) {
      for (int x = 0; x < width; x++) {
        final pixel = image.getPixel(x, y);
        topBrightness += img.getLuminance(pixel);
      }
    }

    for (int y = height - sampleRows; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final pixel = image.getPixel(x, y);
        bottomBrightness += img.getLuminance(pixel);
      }
    }

    // Average brightness
    topBrightness /= (width * sampleRows);
    bottomBrightness /= (width * sampleRows);

    // 🧠 If the bottom is *brighter* than the top significantly,
    // assume the image is upside down (like a face at the bottom)
    final isUpsideDown = bottomBrightness - topBrightness > 30;

    return isUpsideDown;
  }

  Widget _defaultAvatar() => ClipOval(
    child: OverflowBox(
      maxWidth: 100,
      maxHeight: 217,
      child: Image.asset(
        'assets/images/profile_avatar.png',
        width: 100,
        height: 217,
        fit: BoxFit.fill,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final profileImage = user?.data?.profilePicture ?? "";

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (user == null)
          const ShimmerLoader(height: 60, width: 60, radius: 30)
        else
          Stack(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: lightPrimaryColor, width: 3),
                ),
                child: ProfileAvatar(url: profileImage, size: 60),
              ),

              // Badge
              Positioned(
                bottom: 2,
                right: -2,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.grey,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(LucideIcons.badgeCheck, size: 18, color: white),
                ),
              ),
            ],
          ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (user == null)
              const ShimmerLoader(height: 18, width: 120) // name placeholder
            else
              Text(
                "Hi, ${toSentenceCase(user?.data?.fullName?.split(" ").last ?? "")}",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            if (user == null)
              const ShimmerLoader(height: 14, width: 80) // level placeholder
            else
              Text(
                "Account Level: ${toSentenceCase(user?.data?.userLevel ?? "-")}",
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        const Spacer(),
        IconButton(
          onPressed: () => openLiveChat(context),
          icon: Icon(LucideIcons.messagesSquare, size: 35),
        ),
      ],
    );
  }
}
