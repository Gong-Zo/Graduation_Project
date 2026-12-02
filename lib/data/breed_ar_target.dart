/// 견종 추천 사진을 AR 마커로 쓰기 위한 타깃과 소개 문.
import 'breed_match.dart';
import 'breed_names_ko.dart';
import 'dog_breed.dart';

/// 카메라 QR에 넣는 짧은 값. 견종 영어 이름만 실어 카드를 구분한다.
const breedArQrPrefix = 'PB1:';

/// 추천 화면에 뜬 사진 한 장(또는 같은 견종의 여러 장)을 비추면 이 소개가 나온다.
class BreedArTarget {
  const BreedArTarget({
    required this.englishName,
    required this.displayName,
    required this.spokenName,
    required this.photoUrls,
    required this.tagline,
    required this.introText,
    required this.coatHex,
    required this.earStyle,
    required this.bodySize,
  });

  final String englishName;
  final String displayName;
  final String spokenName;
  final List<String> photoUrls;
  final String tagline;
  final String introText;

  /// 카메라 위에 그릴 때 쓰는 털색·귀·크기. 사진이 없어도 강아지가 보이게 한다.
  final String coatHex;
  final String earStyle;
  final String bodySize;

  String get qrPayload => breedArQrPayload(englishName);

  Map<String, Object> toJson() => {
    'id': englishName,
    'displayName': displayName,
    'spokenName': spokenName,
    'photoUrls': photoUrls,
    'tagline': tagline,
    'introText': introText,
    'qrPayload': qrPayload,
    'coatHex': coatHex,
    'earStyle': earStyle,
    'bodySize': bodySize,
  };
}

/// QR·딥링크에 쓰는 페이로드. 공백은 그대로 둔다.
String breedArQrPayload(String englishName) =>
    '$breedArQrPrefix${englishName.trim()}';

/// 카메라가 읽은 문자열에서 견종 영어 이름을 꺼낸다. 아니면 null.
String? parseBreedArQrPayload(String raw) {
  final text = raw.trim();
  if (!text.startsWith(breedArQrPrefix)) return null;
  final name = text.substring(breedArQrPrefix.length).trim();
  return name.isEmpty ? null : name;
}

/// 한국어가 있으면 소개 음성에 한국어만 쓴다.
String breedSpokenName(String englishName) {
  final trimmed = englishName.trim();
  if (trimmed.isEmpty) return trimmed;
  final exact = breedNamesKo[trimmed];
  if (exact != null) return exact;
  for (final entry in breedNamesKo.entries) {
    if (trimmed.toLowerCase() == entry.key.toLowerCase() ||
        trimmed.toLowerCase().contains(entry.key.toLowerCase()) ||
        entry.key.toLowerCase().contains(trimmed.toLowerCase())) {
      return entry.value;
    }
  }
  return trimmed;
}

String _energyTalk(int energy) {
  if (energy <= 2) return '활동량이 낮은 편이라 차분한 하루와도 잘 맞아요.';
  if (energy >= 4) return '뛰어놀 시간이 필요한 편이에요.';
  return '활동량은 중간 정도예요.';
}

String _barkTalk(int barking) {
  if (barking <= 2) return '짖음은 적은 편입니다.';
  if (barking >= 4) return '소리가 나는 편이라 이웃을 한 번 생각해 보면 좋아요.';
  return '짖음은 보통입니다.';
}

/// 화면 점수를 읽지 않고, 사진에 비추면 들을 1인칭 소개를 만든다.
String breedArIntroText(DogBreed breed) {
  final name = breedSpokenName(breed.name);
  return '안녕, 나는 $name야. ${_energyTalk(breed.energy)} ${_barkTalk(breed.barking)} '
      '추천 사진은 참고용이고, 실제 성격은 개체마다 달라요.';
}

String breedArTagline(DogBreed breed) {
  if (breed.energy <= 2) return '차분한 실내 친구';
  if (breed.energy >= 4) return '함께 뛰어놀 친구';
  return '일상에 맞춰 보는 친구';
}

/// 카메라 필터용 생김새. 이름·활동량으로만 고르고, 점수는 쓰지 않는다.
({String coatHex, String earStyle, String bodySize}) breedArLook(DogBreed breed) {
  final name = breed.name.toLowerCase();
  final prick =
      name.contains('husky') ||
      name.contains('shepherd') ||
      name.contains('jindo') ||
      name.contains('corgi') ||
      name.contains('shiba') ||
      name.contains('spitz');
  final drop =
      name.contains('spaniel') ||
      name.contains('beagle') ||
      name.contains('basset') ||
      name.contains('retriever');
  final earStyle = prick
      ? 'prick'
      : drop
      ? 'drop'
      : 'fold';
  final bodySize = breed.energy >= 4
      ? 'large'
      : breed.energy <= 2
      ? 'small'
      : 'medium';
  const coats = [
    '#F4E7D4',
    '#C68642',
    '#8D6E63',
    '#5D4037',
    '#EDE7E1',
    '#FFCC80',
    '#90A4AE',
  ];
  final coatHex = coats[breed.name.hashCode.abs() % coats.length];
  return (coatHex: coatHex, earStyle: earStyle, bodySize: bodySize);
}

/// 추천 견종을 AR 타깃으로 만든다. 사진 비추기는 사진이 있는 것만, 카메라 만나기는 전부.
List<BreedArTarget> breedArTargetsFrom({
  required List<DogBreed> breeds,
  BreedPreference? preference,
  Map<String, List<String>> extraPhotos = const {},
  bool requirePhoto = true,
}) {
  final targets = <BreedArTarget>[];
  for (final breed in breeds) {
    final urls = <String>[
      if (breed.imageLink.isNotEmpty) breed.imageLink,
      ...?extraPhotos[breed.name],
    ];
    final seen = <String>{};
    final photos = [
      for (final url in urls)
        if (url.isNotEmpty && seen.add(url)) url,
    ];
    if (requirePhoto && photos.isEmpty) continue;
    final look = breedArLook(breed);
    targets.add(
      BreedArTarget(
        englishName: breed.name,
        displayName: breedDisplayName(breed.name),
        spokenName: breedSpokenName(breed.name),
        photoUrls: photos,
        tagline: breedArTagline(breed),
        introText: _introWithFit(breed, preference),
        coatHex: look.coatHex,
        earStyle: look.earStyle,
        bodySize: look.bodySize,
      ),
    );
  }
  return targets;
}

String _introWithFit(DogBreed breed, BreedPreference? preference) {
  final base = breedArIntroText(breed);
  if (preference == null) return base;
  final fits = breedFitLines(breed, preference).every((line) => line.fits);
  if (fits) {
    return '$base 지금 고른 생활 조건과도 대체로 맞아요.';
  }
  return '$base 맞는 점과 조심할 점이 있으니, 사진만 보고 정하지는 말아 주세요.';
}
