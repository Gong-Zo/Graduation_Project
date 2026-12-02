/// Open Dog Registry 한 견종. 사진 URL만 쓰고 특성 점수는 Dogs API 값을 유지한다.
import 'dart:convert';

class OpenDogRegistryBreed {
  const OpenDogRegistryBreed({
    required this.id,
    required this.name,
    required this.shortDescription,
    required this.photoUrls,
  });

  final String id;
  final String name;
  final String shortDescription;

  /// 스튜디오 → 실내 → 실외 순. 작은 JPG를 앞에 둔다.
  final List<String> photoUrls;

  String get primaryPhoto => photoUrls.isEmpty ? '' : photoUrls.first;
}

/// 전체 JSON에서 data 배열만 읽는다.
List<OpenDogRegistryBreed> parseOpenDogRegistry(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) return const [];
  final data = decoded['data'];
  if (data is! List) return const [];
  return [
    for (final item in data)
      if (item is Map<String, dynamic>) _breedFromJson(item),
  ];
}

OpenDogRegistryBreed _breedFromJson(Map<String, dynamic> json) {
  final general = json['general'];
  final name = general is Map<String, dynamic>
      ? (general['name'] as String? ?? '')
      : '';
  final shortDescription = general is Map<String, dynamic>
      ? (general['shortDescription'] as String? ?? '')
      : '';
  return OpenDogRegistryBreed(
    id: json['id'] as String? ?? '',
    name: name,
    shortDescription: shortDescription,
    photoUrls: _photoUrls(json['images']),
  );
}

List<String> _photoUrls(Object? images) {
  if (images is! Map<String, dynamic>) return const [];
  final small = images['small'];
  final large = images['large'];
  final urls = <String>[];
  void addFrom(Object? size) {
    if (size is! Map<String, dynamic>) return;
    for (final key in ['studio', 'indoors', 'outdoors']) {
      final url = size[key];
      if (url is String && url.isNotEmpty && !urls.contains(url)) {
        urls.add(url);
      }
    }
  }

  addFrom(small);
  addFrom(large);
  return urls;
}

/// 영어 견종 이름을 레지스트리 항목과 맞춘다. 푸들은 Standard/Toy 등 하위 이름도 허용한다.
OpenDogRegistryBreed? matchOpenDogBreed(
  List<OpenDogRegistryBreed> breeds,
  String englishName,
) {
  final needle = _compactEn(englishName);
  if (needle.isEmpty) return null;
  OpenDogRegistryBreed? contains;
  for (final breed in breeds) {
    final hay = _compactEn(breed.name);
    if (hay == needle) return breed;
    if (contains == null &&
        hay.isNotEmpty &&
        (hay.contains(needle) || needle.contains(hay))) {
      contains = breed;
    }
  }
  return contains;
}

String _compactEn(String value) {
  return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}
