/// 추천 사진 위에 AR용 QR을 겹쳐, 그 카드를 비추면 견종을 찾게 한다.
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../data/breed_ar_target.dart';
import '../shared/network_dog_photo.dart';

class BreedArPhotoCard extends StatelessWidget {
  const BreedArPhotoCard({
    super.key,
    required this.photoUrl,
    required this.englishName,
    this.width = 220,
    this.height = 188,
    this.qrSize = 56,
  });

  final String photoUrl;
  final String englishName;
  final double width;
  final double height;
  final double qrSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          NetworkDogPhoto(
            url: photoUrl,
            width: width,
            height: height,
            borderRadius: 12,
          ),
          Positioned(
            right: 6,
            bottom: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              child: QrImageView(
                data: breedArQrPayload(englishName),
                size: qrSize,
                padding: const EdgeInsets.all(4),
                backgroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
