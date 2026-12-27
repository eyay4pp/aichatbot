import 'dart:io';
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'image_style_data.dart';

class Step1DescribeImage extends StatelessWidget {
  final XFile? referenceImage;
  final String? selectedGender;
  final TextEditingController descriptionController;
  final Set<String> selectedStyleIds;
  final VoidCallback onPickReferenceImage;
  final VoidCallback onRemoveReferenceImage;
  final ValueChanged<String> onGenderSelected;
  final ValueChanged<String> onToggleStyle;
  final VoidCallback onUploadOwnImage;
  final VoidCallback onGenerate;

  const Step1DescribeImage({
    super.key,
    required this.referenceImage,
    required this.selectedGender,
    required this.descriptionController,
    required this.selectedStyleIds,
    required this.onPickReferenceImage,
    required this.onRemoveReferenceImage,
    required this.onGenderSelected,
    required this.onToggleStyle,
    required this.onUploadOwnImage,
    required this.onGenerate,
  });

  bool get canGenerate {
    final hasGender = selectedGender != null && selectedGender!.isNotEmpty;
    final hasDescription = descriptionController.text.trim().isNotEmpty;
    final hasRefImage = referenceImage != null;
    return hasGender && (hasDescription || hasRefImage);
  }

  @override
  Widget build(BuildContext context) {
    const cardBg = Color(0xFF1E1E1E);
    const yellowAccent = Color(0xFFFFE500);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Reference Image
            const Text(
              'Reference Image (Optional)',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (referenceImage == null)
              GestureDetector(
                onTap: onPickReferenceImage,
                child: CustomPaint(
                  painter: _DashedRectPainter(color: Colors.grey.shade600, strokeWidth: 1.5, gap: 6),
                  child: Container(
                    height: 120,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined, color: Colors.grey.shade400, size: 32),
                        const SizedBox(height: 8),
                        Text(
                          '+ Reference images',
                          style: TextStyle(color: Colors.grey.shade300, fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          File(referenceImage!.path),
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: GestureDetector(
                          onTap: onRemoveReferenceImage,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close, color: Colors.white, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'A similar avatar will be generated based on this image',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
                ],
              ),
            const SizedBox(height: 24),

            // 2. Gender (Required)
            Row(
              children: [
                const Text(
                  'Gender',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Text(' *', style: TextStyle(color: Colors.redAccent, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _buildGenderCard('Male', cardBg, yellowAccent)),
                const SizedBox(width: 8),
                Expanded(child: _buildGenderCard('Female', cardBg, yellowAccent)),
                const SizedBox(width: 8),
                Expanded(child: _buildGenderCard('Non-binary', cardBg, yellowAccent)),
              ],
            ),
            const SizedBox(height: 24),

            // 3. Image Description
            Row(
              children: [
                const Text(
                  'Image Description',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                if (referenceImage == null)
                  const Text(' *', style: TextStyle(color: Colors.redAccent, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: descriptionController,
                maxLines: 4,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Describe facial features, body shape, movements, expressions, clothing, scenes, etc.',
                  hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 4. Image Style
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Image Style',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${selectedStyleIds.length}/4',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: availableImageStyles.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final style = availableImageStyles[index];
                  final isSelected = selectedStyleIds.contains(style.id);
                  return GestureDetector(
                    onTap: () => onToggleStyle(style.id),
                    child: Container(
                      width: 130,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected ? yellowAccent.withValues(alpha: 0.15) : cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? yellowAccent : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: double.infinity,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade800,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: _buildStyleThumbnail(style, isSelected, yellowAccent),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            style.name,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected ? yellowAccent : Colors.white,
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // 5. "I've got an image on hand. [Upload]"
            Center(
              child: TextButton(
                onPressed: onUploadOwnImage,
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    children: const [
                      TextSpan(text: "I've got an image on hand. "),
                      TextSpan(
                        text: '[Upload]',
                        style: TextStyle(color: yellowAccent, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 6. Generate Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: yellowAccent,
                  disabledBackgroundColor: Colors.grey.shade800,
                  foregroundColor: Colors.black,
                  disabledForegroundColor: Colors.grey.shade600,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                  elevation: 0,
                ),
                onPressed: canGenerate ? onGenerate : null,
                child: const Text(
                  'Generate',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStyleThumbnail(ImageStyle style, bool isSelected, Color yellowAccent) {
    if (style.thumbnailAsset != null && style.thumbnailAsset!.isNotEmpty) {
      return Image.asset(
        style.thumbnailAsset!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholderThumbnail(isSelected, yellowAccent),
      );
    }
    if (style.thumbnailUrl != null && style.thumbnailUrl!.isNotEmpty) {
      return Image.network(
        style.thumbnailUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholderThumbnail(isSelected, yellowAccent),
      );
    }
    return _buildPlaceholderThumbnail(isSelected, yellowAccent);
  }

  Widget _buildPlaceholderThumbnail(bool isSelected, Color yellowAccent) {
    return Container(
      color: Colors.grey.shade800,
      alignment: Alignment.center,
      child: Icon(
        Icons.palette_outlined,
        color: isSelected ? yellowAccent : Colors.grey.shade400,
        size: 28,
      ),
    );
  }

  Widget _buildGenderCard(String gender, Color cardBg, Color yellowAccent) {
    final isSelected = selectedGender == gender;
    return GestureDetector(
      onTap: () => onGenderSelected(gender),
      child: Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? yellowAccent.withValues(alpha: 0.15) : cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? yellowAccent : Colors.transparent,
            width: 2,
          ),
        ),
        child: Text(
          gender,
          style: TextStyle(
            color: isSelected ? yellowAccent : Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;

  _DashedRectPainter({
    required this.color,
    this.strokeWidth = 1.0,
    this.gap = 5.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(14),
    );

    final Path path = Path()..addRRect(rrect);

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final double len = (distance + gap > metric.length) ? metric.length - distance : gap;
        canvas.drawPath(metric.extractPath(distance, distance + len), paint);
        distance += gap * 2;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth || oldDelegate.gap != gap;
  }
}
