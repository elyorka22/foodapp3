import '../config/app_config.dart';

/// Aligns with frontend/src/lib/image-url.ts
String? resolveImageUrl(String? url) {
  if (url == null || url.trim().isEmpty) return null;
  final trimmed = url.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  if (trimmed.startsWith('//')) return 'https:$trimmed';
  final base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/api/v1/?$'), '');
  return '$base${trimmed.startsWith('/') ? '' : '/'}$trimmed';
}

String? thumbImageUrl(String? url) {
  final resolved = resolveImageUrl(url);
  if (resolved == null) return null;
  if (!resolved.startsWith('http://') && !resolved.startsWith('https://')) {
    return resolved;
  }
  return _withThumbSuffix(resolved);
}

String _withThumbSuffix(String url) {
  final queryAt = url.indexOf('?');
  final path = queryAt == -1 ? url : url.substring(0, queryAt);
  final query = queryAt == -1 ? '' : url.substring(queryAt);
  if (path.contains('-w640.')) return url;
  final slash = path.lastIndexOf('/');
  final dot = path.lastIndexOf('.');
  if (dot <= slash) return url;
  return '${path.substring(0, dot)}-w640${path.substring(dot)}$query';
}

int imageWidthBucket(int width) {
  const steps = [160, 320, 480, 640, 960];
  for (final step in steps) {
    if (width <= step) return step;
  }
  return 960;
}

/// Smaller copy from the API. The phone falls back to [resolveImageUrl] if this fails.
String? displayImageUrl(String? url, {required int width}) {
  final resolved = resolveImageUrl(url);
  if (resolved == null) return null;
  if (!resolved.startsWith('http://') && !resolved.startsWith('https://')) {
    return resolved;
  }
  final bucket = imageWidthBucket(width);
  final api = AppConfig.normalizedApiBaseUrl;
  return '$api/media/image?w=$bucket&src=${Uri.encodeQueryComponent(resolved)}';
}
