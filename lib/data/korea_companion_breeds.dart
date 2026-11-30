/// 한국에서 흔히 기르는 동반견만 추천에 쓴다. 지정 맹견과 희귀·사역견은 뺀다.
/// 동물보호법 지정 맹견은 추천하지 않는다. 허가·입양 가능 여부는 말하지 않는다.
import 'dog_breed.dart';

/// 동물보호법 시행규칙 지정 맹견·그 계열. 이름에 이 토막이 있으면 추천에서 뺀다.
const koreaDesignatedDangerousTokens = <String>[
  'pit bull',
  'pitbull',
  'american staffordshire',
  'staffordshire bull',
  'staffordshire terrier',
  'rottweiler',
  'tosa',
  'dogo argentino',
  'presa canario',
  'cane corso',
  'boerboel',
  'fila brasileiro',
];

/// Dogs API 영어 이름에 이 토막이 있으면 국내 동반견으로 본다.
/// 동물등록·분양에서 자주 보이는 소형·중형 위주이고, 희귀 하운드·가축 수호견은 넣지 않는다.
const koreaCompanionNameTokens = <String>[
  'maltese',
  'poodle',
  'pomeranian',
  'chihuahua',
  'yorkshire terrier',
  'shih tzu',
  'bichon',
  'jindo',
  'spitz',
  'french bulldog',
  'bulldog',
  'pembroke',
  'corgi',
  'golden retriever',
  'labrador',
  'dachshund',
  'border collie',
  'beagle',
  'schnauzer',
  'shiba',
  'cocker spaniel',
  'papillon',
  'cavalier',
  'pug',
  'boston terrier',
  'miniature pinscher',
  'siberian husky',
  'samoyed',
  'german shepherd',
  'pekingese',
  'west highland',
  'italian greyhound',
  'coton de tulear',
  'husky',
];

/// 활동량별로 국내 견종을 이름으로 보강 검색한다. API energy 결과가 외국 희귀견만 올 때 쓴다.
const koreaCompanionSearchNames = <int, List<String>>{
  1: ['Maltese', 'Shih Tzu', 'Pekingese', 'Pug'],
  2: ['Poodle', 'Bichon Frise', 'Cavalier', 'French Bulldog', 'Chihuahua'],
  3: ['Beagle', 'Cocker Spaniel', 'Shiba Inu', 'Jindo', 'Schnauzer'],
  4: [
    'Golden Retriever',
    'Labrador Retriever',
    'Pembroke Welsh Corgi',
    'Border Collie',
  ],
  5: ['Siberian Husky', 'Samoyed', 'German Shepherd Dog'],
};

String _folded(String name) => name.trim().toLowerCase();

/// 지정 맹견·그 계열이면 true.
bool isDesignatedDangerousDog(String englishName) {
  final name = _folded(englishName);
  return koreaDesignatedDangerousTokens.any(name.contains);
}

/// 국내에서 흔히 키우는 동반견이면 true. 맹견은 false.
bool isKoreaCompanionBreed(String englishName) {
  if (isDesignatedDangerousDog(englishName)) return false;
  final name = _folded(englishName);
  return koreaCompanionNameTokens.any(name.contains);
}

/// 추천 목록에서 국내 동반견만 남긴다. 이름 기준이며 개체 성향은 보지 않는다.
List<DogBreed> keepKoreaCompanionBreeds(Iterable<DogBreed> breeds) {
  return [
    for (final breed in breeds)
      if (isKoreaCompanionBreed(breed.name)) breed,
  ];
}
