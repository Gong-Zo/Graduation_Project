/// 공공데이터 유기동물·보호센터 API. 키가 비면 빈 목록만 돌려준다.
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../diagnosis/guide/local_api_key.dart';
import '../diagnosis/guide/local_key_file.dart';
import 'animal_shelter.dart';
import 'rescued_breed_match.dart';
import 'rescued_dog.dart';

class AbandonmentApiException implements Exception {
  const AbandonmentApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 개는 upkind 417000. 테스트는 serviceKey를 넘겨 실제 키 파일을 읽지 않는다.
class AbandonmentApiClient {
  AbandonmentApiClient({http.Client? client, String? serviceKey})
    : _client = client ?? http.Client(),
      _serviceKey = serviceKey?.trim();

  final http.Client _client;
  final String? _serviceKey;

  static const _envServiceKey = String.fromEnvironment(
    'DATA_GO_KR_SERVICE_KEY',
  );

  static final _dogEndpoint = Uri.parse(
    'https://apis.data.go.kr/1543061/abandonmentPublicService_v2/abandonmentPublic_v2',
  );
  static final _sidoEndpoint = Uri.parse(
    'https://apis.data.go.kr/1543061/abandonmentPublicService_v2/sido_v2',
  );
  static final _sigunguEndpoint = Uri.parse(
    'https://apis.data.go.kr/1543061/abandonmentPublicService_v2/sigungu_v2',
  );
  /// 유기동물 서비스의 보호소 목록. 센터 상세 API는 별도 신청이라 이 키에서 403이 난다.
  static final _shelterEndpoint = Uri.parse(
    'https://apis.data.go.kr/1543061/abandonmentPublicService_v2/shelter_v2',
  );

  /// 공공데이터 키가 없어도 앱은 실행된다. 조회만 생략한다.
  bool get isConfigured => _serviceKey == null
      ? localDataGoKrServiceKey.trim().isNotEmpty ||
            _envServiceKey.trim().isNotEmpty
      : _serviceKey.isNotEmpty;

  Future<String> _resolvedKey() async {
    if (_serviceKey != null) return _serviceKey;
    if (localDataGoKrServiceKey.trim().isNotEmpty) {
      return localDataGoKrServiceKey.trim();
    }
    if (_envServiceKey.trim().isNotEmpty) return _envServiceKey.trim();
    return readLocalApiKey('localDataGoKrServiceKey');
  }

  Future<List<RescuedDog>> fetchRecentDogs({
    int days = 30,
    int rows = 8,
    String? careRegNo,
    String? uprCd,
    String? orgCd,
  }) async {
    final key = await _resolvedKey();
    if (key.isEmpty) return const [];

    final end = DateTime.now();
    final start = end.subtract(Duration(days: days));
    return parseRescuedDogs(
      await _get(_dogEndpoint, {
        'serviceKey': key,
        '_type': 'json',
        'upkind': '417000',
        'pageNo': '1',
        'numOfRows': '$rows',
        'bgnde': _ymd(start),
        'endde': _ymd(end),
        if (careRegNo != null && careRegNo.isNotEmpty) 'care_reg_no': careRegNo,
        if (uprCd != null && uprCd.isNotEmpty) 'upr_cd': uprCd,
        if (orgCd != null && orgCd.isNotEmpty) 'org_cd': orgCd,
      }, '구조동물'),
    );
  }

  /// 최근 공고 중에서 추천 견종 이름과 맞는 보호동물만 남긴다.
  Future<List<RescuedDog>> fetchDogsForBreed({
    required String englishName,
    int days = 45,
    int rows = 80,
    int limit = 6,
    String? uprCd,
    String? orgCd,
  }) async {
    return fetchDogsForBreeds(
      englishNames: [englishName],
      days: days,
      rows: rows,
      limit: limit,
      uprCd: uprCd,
      orgCd: orgCd,
    );
  }

  /// 추천 견종 여러 마리에 맞는 공고. 집 근처면 시도·시군구 코드를 넣는다.
  Future<List<RescuedDog>> fetchDogsForBreeds({
    required List<String> englishNames,
    int days = 60,
    int rows = 100,
    int limit = 24,
    String? uprCd,
    String? orgCd,
    String sidoName = '',
    String sigunguName = '',
  }) async {
    if (englishNames.isEmpty) return const [];
    final dogs = await fetchRecentDogs(
      days: days,
      rows: rows,
      uprCd: uprCd,
      orgCd: orgCd,
    );
    return filterRescuedDogsForBreeds(
      dogs,
      englishNames,
      limit: limit,
      sidoName: sidoName,
      sigunguName: sigunguName,
    );
  }

  Future<List<RegionCode>> fetchSido() async {
    final key = await _resolvedKey();
    if (key.isEmpty) return const [];
    return parseRegionCodes(
      await _get(_sidoEndpoint, {
        'serviceKey': key,
        '_type': 'json',
        'numOfRows': '20',
        'pageNo': '1',
      }, '시도'),
    );
  }

  Future<List<RegionCode>> fetchSigungu(String uprCd) async {
    final key = await _resolvedKey();
    if (key.isEmpty || uprCd.isEmpty) return const [];
    return parseRegionCodes(
      await _get(_sigunguEndpoint, {
        'serviceKey': key,
        '_type': 'json',
        'upr_cd': uprCd,
        'numOfRows': '50',
        'pageNo': '1',
      }, '시군구'),
    );
  }

  Future<List<AnimalShelter>> fetchShelters({
    String? uprCd,
    String? orgCd,
    String? name,
    int rows = 100,
  }) async {
    final key = await _resolvedKey();
    if (key.isEmpty) return const [];
    if (uprCd == null || uprCd.isEmpty || orgCd == null || orgCd.isEmpty) {
      return const [];
    }
    final listed = parseAnimalShelters(
      await _get(_shelterEndpoint, {
        'serviceKey': key,
        '_type': 'json',
        'numOfRows': '$rows',
        'pageNo': '1',
        'upr_cd': uprCd,
        'org_cd': orgCd,
      }, '보호소'),
    );
    final query = name?.trim() ?? '';
    final filtered = query.isEmpty
        ? listed
        : [
            for (final shelter in listed)
              if (shelter.name.contains(query)) shelter,
          ];
    return uniqueShelters(
      await _withDogContacts(filtered, uprCd: uprCd, orgCd: orgCd),
    );
  }

  /// shelter_v2는 이름·번호만 주므로, 같은 지역 공고에서 주소·전화를 채운다.
  Future<List<AnimalShelter>> _withDogContacts(
    List<AnimalShelter> shelters, {
    required String uprCd,
    required String orgCd,
  }) async {
    if (shelters.isEmpty) return shelters;
    List<RescuedDog> dogs = const [];
    try {
      dogs = await fetchRecentDogs(days: 90, rows: 80, uprCd: uprCd, orgCd: orgCd);
    } catch (_) {}
    final addressById = <String, String>{};
    final phoneById = <String, String>{};
    for (final dog in dogs) {
      if (dog.careRegNo.isEmpty) continue;
      if (dog.shelterAddress.isNotEmpty) {
        addressById[dog.careRegNo] = dog.shelterAddress;
      }
      if (dog.careTel.isNotEmpty) {
        phoneById[dog.careRegNo] = dog.careTel;
      }
    }
    return [
      for (final shelter in shelters)
        shelter.copyWith(
          address: shelter.address.isNotEmpty
              ? shelter.address
              : (addressById[shelter.id] ?? ''),
          phone: shelter.phone.isNotEmpty
              ? shelter.phone
              : (phoneById[shelter.id] ?? ''),
        ),
    ];
  }

  Future<String> _get(
    Uri endpoint,
    Map<String, String> query,
    String label,
  ) async {
    final response = await _client
        .get(endpoint.replace(queryParameters: query))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw AbandonmentApiException(
        response.statusCode == 403
            ? '$label 권한이 없습니다. 유기동물 조회 서비스 키인지 확인해 주세요. (403)'
            : '$label 조회에 실패했습니다. (${response.statusCode})',
      );
    }
    return response.body;
  }

  static String _ymd(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}$month$day';
  }
}

List<dynamic> dataGoKrRows(String body, String label) {
  late final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    throw AbandonmentApiException('$label 응답이 JSON이 아닙니다.');
  }
  if (decoded is! Map<String, dynamic>) {
    throw AbandonmentApiException('$label 응답 형식이 올바르지 않습니다.');
  }
  final response = decoded['response'];
  if (response is! Map<String, dynamic>) {
    throw AbandonmentApiException('$label 응답 형식이 올바르지 않습니다.');
  }
  final header = response['header'];
  if (header is Map<String, dynamic>) {
    final code = '${header['resultCode']}';
    if (code != '00') {
      final message = header['resultMsg'] as String? ?? '$label 조회에 실패했습니다.';
      throw AbandonmentApiException(message);
    }
  }
  final bodyMap = response['body'];
  if (bodyMap is! Map<String, dynamic>) return const [];
  final items = bodyMap['items'];
  if (items == null || items == '') return const [];
  if (items is! Map<String, dynamic>) return const [];
  final item = items['item'];
  return switch (item) {
    List<dynamic> list => list,
    Map<String, dynamic> one => [one],
    _ => const <dynamic>[],
  };
}

/// 공공데이터 사진 URL. HTTP 다운로드 주소를 브라우저가 열 수 있는 HTTPS 파일로 바꾼다.
String normalizeShelterPhotoUrl(String raw) {
  final url = raw.trim();
  if (url.isEmpty) return '';
  final filesAt = url.indexOf('/files/shelter/');
  if (filesAt >= 0) {
    return 'https://www.animal.go.kr${url.substring(filesAt)}';
  }
  if (url.startsWith('http://')) {
    return 'https://${url.substring('http://'.length)}';
  }
  return url;
}

/// popfile1이 비면 예전 popfile·보조 사진을 쓴다.
String shelterPhotoFromRow(Map<String, dynamic> row) {
  for (final key in ['popfile1', 'popfile', 'popfile2']) {
    final value = _field(row, key);
    if (value.isNotEmpty) return normalizeShelterPhotoUrl(value);
  }
  return '';
}

String _field(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value == null) return '';
  return '$value'.trim();
}

String _hours(Map<String, dynamic> row, String startKey, String endKey) {
  final start = _field(row, startKey);
  final end = _field(row, endKey);
  if (start.isEmpty && end.isEmpty) return '';
  if (end.isEmpty) return start;
  if (start.isEmpty) return end;
  return '$start ~ $end';
}

/// 공공데이터 JSON의 items를 RescuedDog 목록으로 바꾼다.
List<RescuedDog> parseRescuedDogs(String body) {
  return [
    for (final row in dataGoKrRows(body, '구조동물'))
      if (row is Map<String, dynamic>)
        RescuedDog(
          noticeNo: _field(row, 'noticeNo'),
          breedName: _field(row, 'kindNm'),
          age: _field(row, 'age'),
          sex: _field(row, 'sexCd'),
          processState: _field(row, 'processState'),
          shelterName: _field(row, 'careNm'),
          shelterAddress: _field(row, 'careAddr'),
          imageUrl: shelterPhotoFromRow(row),
          foundDate: _field(row, 'happenDt'),
          careRegNo: _field(row, 'careRegNo'),
          careTel: _field(row, 'careTel'),
        ),
  ];
}

List<RegionCode> parseRegionCodes(String body) {
  return [
    for (final row in dataGoKrRows(body, '지역'))
      if (row is Map<String, dynamic>)
        RegionCode(code: _field(row, 'orgCd'), name: _field(row, 'orgdownNm')),
  ];
}

List<AnimalShelter> parseAnimalShelters(String body) {
  return uniqueShelters([
    for (final row in dataGoKrRows(body, '보호소'))
      if (row is Map<String, dynamic>)
        AnimalShelter(
          id: _field(row, 'careRegNo').isEmpty
              ? _field(row, 'careNm')
              : _field(row, 'careRegNo'),
          name: _field(row, 'careNm'),
          address: _field(row, 'careAddr').isEmpty
              ? _field(row, 'jibunAddr')
              : _field(row, 'careAddr'),
          jibunAddress: _field(row, 'jibunAddr'),
          phone: _field(row, 'careTel'),
          orgName: _field(row, 'orgNm'),
          divisionName: _field(row, 'divisionNm'),
          saveTarget: _field(row, 'saveTrgtAnimal'),
          weekdayHours: _hours(row, 'weekOprStime', 'weekOprEtime'),
          weekendHours: _hours(row, 'weekendOprStime', 'weekendOprEtime'),
          closeDay: _field(row, 'closeDay'),
        ),
  ]);
}

/// 공공데이터가 같은 센터를 여러 줄로 줄 때가 있어 한 곳만 남긴다.
List<AnimalShelter> uniqueShelters(List<AnimalShelter> shelters) {
  final byId = <String, AnimalShelter>{};
  for (final shelter in shelters) {
    final idKey = shelter.id.isNotEmpty ? shelter.id : '${shelter.name}|${shelter.address}|${shelter.phone}';
    final current = byId[idKey];
    if (current == null) {
      byId[idKey] = shelter;
      continue;
    }
    byId[idKey] = current.copyWith(
      address: current.address.isNotEmpty ? current.address : shelter.address,
      phone: current.phone.isNotEmpty ? current.phone : shelter.phone,
    );
  }
  final byPlace = <String, AnimalShelter>{};
  for (final shelter in byId.values) {
    final place = '${shelter.name}|${shelter.address}|${shelter.phone}';
    byPlace.putIfAbsent(place, () => shelter);
  }
  return byPlace.values.toList();
}
