import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Decode widths, in real pixels. A phone shows a cover or an avatar at 50-130
/// points, so decoding the full picture wastes memory and makes lists stutter.
const kThumbWidth = 400;
const kCoverWidth = 800;

/// Keeps downloaded pictures on the phone, so they show right away the next
/// time the app opens instead of being downloaded again.
///
/// A picture is saved under its full URL. A replaced picture always gets a new
/// URL (a new file name or a new `?v=`), so an old one is never shown for it.
final _pictures = CacheManager(
  Config(
    'deerPictures',
    stalePeriod: const Duration(days: 30),
    maxNrOfCacheObjects: 500,
  ),
);

/// Use this instead of NetworkImage / Image.network.
/// Pass [width] null only where the full picture is needed (zooming in).
ImageProvider netImage(String url, {int? width = kThumbWidth}) {
  final image = CachedNetworkImageProvider(url, cacheManager: _pictures);
  if (width == null) return image;
  return ResizeImage(image, width: width);
}

/// Forgets a picture that was replaced or deleted.
Future<void> evictNetImage(String url) async {
  for (final width in const [null, kThumbWidth, kCoverWidth]) {
    await netImage(url, width: width).evict();
  }
  await _pictures.removeFile(url);
}
