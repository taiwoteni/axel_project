import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'dart:io';

CacheManager cache_manager = new DefaultCacheManager();

BoxDecoration customImageDec(String url) {

  return BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.grey.shade400.withOpacity(0.3),
      image: DecorationImage(
        image: NetworkImage(url),
        fit: BoxFit.cover,
      ));
}

BoxDecoration defaultImageDec() {
  return const BoxDecoration(
      shape: BoxShape.circle,
      image: DecorationImage(
          image: AssetImage("images/illustrations/no_profile.webp"),
          fit: BoxFit.cover));
}

Future<BoxDecoration> load_cache_image(String url)async {
  File cached_image = await DefaultCacheManager().getSingleFile(url);
  return BoxDecoration(
    shape: BoxShape.rectangle,
    image: DecorationImage(image: FileImage(
      cached_image,
    ),
        fit: BoxFit.cover),
  );
}

