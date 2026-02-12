import 'dart:convert';
import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  final String? photoUrl;
  final String userName;
  final double radius;
  final Color? backgroundColor;
  final Color? textColor;

  const UserAvatar({
    super.key,
    this.photoUrl,
    required this.userName,
    this.radius = 20,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    ImageProvider? backgroundImage;

    if (photoUrl != null && photoUrl!.isNotEmpty) {
      if (photoUrl!.startsWith('http')) {
        backgroundImage = NetworkImage(photoUrl!);
      } else {
        try {
          // Verify it's valid base64
          base64Decode(photoUrl!);
          backgroundImage = MemoryImage(base64Decode(photoUrl!));
        } catch (e) {
          debugPrint('Invalid base64 string for user avatar: $e');
        }
      }
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? Colors.grey[300],
      backgroundImage: backgroundImage,
      child: backgroundImage == null
          ? Text(
              userName.isNotEmpty ? userName[0].toUpperCase() : '?',
              style: TextStyle(
                color: textColor ?? Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: radius,
              ),
            )
          : null,
    );
  }
}
