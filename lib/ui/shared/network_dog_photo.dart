/// 보호동물·견종 네트워크 사진. Chrome에서는 img 태그로 CORS 없이 보여 준다.
import 'package:flutter/material.dart';

class NetworkDogPhoto extends StatelessWidget {
  const NetworkDogPhoto({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 0,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: const Color(0xFFEAF5FB),
      alignment: Alignment.center,
      child: Icon(
        Icons.pets,
        size: (height != null && height! < 80) ? 28 : 48,
        color: const Color(0xFF438FB8),
      ),
    );
    final image = url.isEmpty
        ? placeholder
        : Image.network(
            url,
            width: width,
            height: height,
            fit: fit,
            webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
            errorBuilder: (_, _, _) => placeholder,
          );
    if (borderRadius <= 0) return image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: image,
    );
  }
}
