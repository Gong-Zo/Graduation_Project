/// 견종 사진을 QR 없이 알아보기 위한 dHash. 마사회 입간판처럼 그림을 비추면 쓴다.

/// 한 견종 사진의 지문. 카메라 프레임과 해밍 거리로 비교한다.
class BreedArFingerprint {
  const BreedArFingerprint({required this.id, required this.bits});

  final String id;
  final int bits;
}

/// 9×8 밝기(왼쪽→오른쪽, 위→아래)로 64비트 dHash를 만든다.
int breedArDHashFromGray(List<int> gray9x8) {
  if (gray9x8.length < 72) return 0;
  var bits = 0;
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      final i = y * 9 + x;
      if (gray9x8[i] > gray9x8[i + 1]) {
        bits |= 1 << (y * 8 + x);
      }
    }
  }
  return bits;
}

int breedArHamming(int a, int b) {
  var x = a ^ b;
  var n = 0;
  while (x != 0) {
    n += x & 1;
    x >>= 1;
  }
  return n;
}

/// 가로·세로 격자에서 밝기를 뽑아 지문을 만든다.
int breedArDHashFromGrid({
  required int width,
  required int height,
  required int Function(int x, int y) grayAt,
}) {
  if (width < 2 || height < 2) return 0;
  final gray = <int>[];
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 9; x++) {
      final px = ((x + 0.5) * width / 9).floor().clamp(0, width - 1);
      final py = ((y + 0.5) * height / 8).floor().clamp(0, height - 1);
      gray.add(grayAt(px, py));
    }
  }
  return breedArDHashFromGray(gray);
}

/// 가장 가까운 지문을 고른다. 비슷하면 오인하지 않도록 간격이 있을 때만 인정한다.
String? matchBreedArFingerprint(
  int frameBits,
  List<BreedArFingerprint> hashes, {
  int maxDistance = 14,
  int minGap = 3,
}) {
  if (hashes.isEmpty) return null;
  var bestId = '';
  var best = 65;
  var second = 65;
  for (final item in hashes) {
    final d = breedArHamming(frameBits, item.bits);
    if (d < best) {
      second = best;
      best = d;
      bestId = item.id;
    } else if (d < second) {
      second = d;
    }
  }
  if (best <= maxDistance && second - best >= minGap) return bestId;
  return null;
}
