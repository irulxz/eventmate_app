import 'dart:io';

import 'package:flutter/material.dart';

import '../config/api_config.dart';

/// Widget avatar pengguna dengan dukungan foto lokal sementara, URL server, atau inisial nama.
class UserAvatar extends StatelessWidget {
  final String name;
  final String? avatarPath;
  final String? localFilePath;
  final double radius;

  const UserAvatar({
    super.key,
    required this.name,
    this.avatarPath,
    this.localFilePath,
    this.radius = 36,
  });

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().isNotEmpty
        ? name.trim().substring(0, 1).toUpperCase()
        : '?';

    if (localFilePath != null && localFilePath!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: FileImage(File(localFilePath!)),
      );
    }

    final url = ApiConfig.imageUrl(avatarPath);
    if (url != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFDBEAFE),
        backgroundImage: NetworkImage(url),
        onBackgroundImageError: (_, _) {},
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFDBEAFE),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: radius * 0.7,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF1D4ED8),
        ),
      ),
    );
  }
}
