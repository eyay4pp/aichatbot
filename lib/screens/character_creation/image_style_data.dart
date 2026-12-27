class ImageStyle {
  final String id;
  final String name;
  final String promptTags;
  final String? thumbnailAsset;
  final String? thumbnailUrl;

  const ImageStyle({
    required this.id,
    required this.name,
    required this.promptTags,
    this.thumbnailAsset,
    this.thumbnailUrl,
  });
}

const List<ImageStyle> availableImageStyles = [
  ImageStyle(
    id: 'manga_bw',
    name: 'Classic Black & White Manga',
    promptTags: 'manga style, monochrome, high contrast lineart, screentone, detailed black and white',
    thumbnailUrl: 'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=300&q=80',
  ),
  ImageStyle(
    id: 'lineart_flat',
    name: 'Line Art with Flat Colors',
    promptTags: 'clean line art, flat colors, modern vector illustration, crisp outlines, vibrant highlights',
    thumbnailUrl: 'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?w=300&q=80',
  ),
  ImageStyle(
    id: 'vibrant_cartoon',
    name: 'Vibrant Cartoon Illustration',
    promptTags: 'vibrant cartoon illustration, rich colorful shading, expressive, high quality digital painting',
    thumbnailUrl: 'https://images.unsplash.com/photo-1534447677768-be436bb09401?w=300&q=80',
  ),
  ImageStyle(
    id: 'warm_style',
    name: 'Warm Style',
    promptTags: 'warm color palette, soft golden ambient lighting, cozy atmosphere, gentle digital artwork',
    thumbnailUrl: 'https://images.unsplash.com/photo-1579783900882-c0d3dad7b119?w=300&q=80',
  ),
];
