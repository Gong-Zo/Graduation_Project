/// 공공데이터 kindNm과 추천 견종 영어 이름을 맞춘다. 믹스견은 특정 견종으로 치지 않는다.
import 'breed_names_ko.dart';
import 'rescued_dog.dart';

/// [개] 접두와 공백을 뺀 비교용 문자열.
String compactKindName(String value) {
  return value
      .replaceAll(RegExp(r'\[개\]'), '')
      .replaceAll(RegExp(r'\s+'), '')
      .toLowerCase();
}

/// 이 보호동물이 해당 영어 견종으로 보이는지.
bool rescuedDogMatchesBreed(RescuedDog dog, String englishName) {
  final kind = compactKindName(dog.breedName);
  if (kind.isEmpty) return false;
  if (kind.contains('믹스') || kind.contains('잡종') || kind.contains('mix')) {
    return false;
  }
  final korean = breedNamesKo[englishName]?.replaceAll(' ', '') ?? '';
  if (korean.isNotEmpty && kind.contains(korean.toLowerCase())) return true;

  final english = compactKindName(englishName);
  if (english.isNotEmpty && kind.contains(english)) return true;

  for (final entry in breedSearchAliases.entries) {
    final alias = entry.key;
    if (!entry.value.any(
      (name) => name.toLowerCase() == englishName.toLowerCase(),
    )) {
      continue;
    }
    if (alias.length < 3) continue;
    if (kind.contains(alias)) return true;
  }
  return false;
}

List<RescuedDog> filterRescuedDogsForBreed(
  List<RescuedDog> dogs,
  String englishName, {
  int limit = 6,
}) {
  return filterRescuedDogsForBreeds(dogs, [englishName], limit: limit);
}

/// 추천 견종 여러 이름에 맞는 공고만 남긴다. 같은 공고번호는 한 번만 둔다.
List<RescuedDog> filterRescuedDogsForBreeds(
  List<RescuedDog> dogs,
  List<String> englishNames, {
  int limit = 24,
  String sidoName = '',
  String sigunguName = '',
}) {
  final unique = <String, RescuedDog>{};
  for (final dog in dogs) {
    if (!englishNames.any((name) => rescuedDogMatchesBreed(dog, name))) {
      continue;
    }
    if (!rescuedDogInRegion(
      dog,
      sidoName: sidoName,
      sigunguName: sigunguName,
    )) {
      continue;
    }
    final key = dog.noticeNo.isNotEmpty
        ? dog.noticeNo
        : '${dog.breedName}|${dog.shelterName}|${dog.imageUrl}';
    unique[key] = dog;
  }
  final matched = unique.values.toList();
  if (matched.length <= limit) return matched;
  return matched.take(limit).toList();
}

/// 보호소 주소가 고른 시도·시군구를 포함하는지. 주소가 비면 API 지역 필터를 믿는다.
bool rescuedDogInRegion(
  RescuedDog dog, {
  String sidoName = '',
  String sigunguName = '',
}) {
  final addr = dog.shelterAddress.replaceAll(RegExp(r'\s+'), '');
  if (addr.isEmpty) return true;
  if (sidoName.isNotEmpty) {
    final sido = sidoName.replaceAll(RegExp(r'\s+'), '');
    final short = sido.replaceAll(
      RegExp(r'(특별자치시|특별자치도|광역시|특별시|자치시|자치도|도)$'),
      '',
    );
    if (!addr.contains(sido) && (short.isEmpty || !addr.contains(short))) {
      return false;
    }
  }
  if (sigunguName.isNotEmpty) {
    final gungu = sigunguName.replaceAll(RegExp(r'\s+'), '');
    if (gungu.isNotEmpty && !addr.contains(gungu)) return false;
  }
  return true;
}
