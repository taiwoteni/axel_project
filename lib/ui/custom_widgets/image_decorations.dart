import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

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
