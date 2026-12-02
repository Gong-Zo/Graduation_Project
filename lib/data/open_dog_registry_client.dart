/// Open Dog Registry. 키 없이 전체 견종 JSON을 한 번 받아 사진을 찾는다.
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'open_dog_registry.dart';

class OpenDogRegistryException implements Exception {
  const OpenDogRegistryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 응답이 통째로라 메모리에만 캐시한다. 저장소가 바뀔 때만 데이터가 바뀐다.
class OpenDogRegistryClient {
  OpenDogRegistryClient({http.Client? client, Uri? endpoint})
    : _client = client ?? http.Client(),
      _endpoint = endpoint ?? defaultEndpoint;

  final http.Client _client;
  final Uri _endpoint;
  List<OpenDogRegistryBreed>? _cache;

  /// CORS가 열려 있어 Chrome에서도 호출할 수 있다.
  static final defaultEndpoint = Uri.parse('https://v1-3k26ucvzka-uc.a.run.app');

  Future<List<OpenDogRegistryBreed>> loadAll() async {
    if (_cache != null) return _cache!;
    final http.Response response;
    try {
      response = await _client.get(_endpoint).timeout(const Duration(seconds: 25));
    } on http.ClientException catch (error) {
      throw OpenDogRegistryException(_networkMessage(error));
    }
    if (response.statusCode != 200) {
      throw OpenDogRegistryException(
        '견종 사진을 불러오지 못했습니다. (${response.statusCode})',
      );
    }
    _cache = parseOpenDogRegistry(response.body);
    return _cache!;
  }

  Future<OpenDogRegistryBreed?> findByName(String englishName) async {
    return matchOpenDogBreed(await loadAll(), englishName);
  }

  /// 목록 썸네일용. 없으면 빈 문자열.
  Future<String> primaryPhotoFor(String englishName) async {
    final breed = await findByName(englishName);
    return breed?.primaryPhoto ?? '';
  }

  static String _networkMessage(Object error) {
    if (kIsWeb) {
      return '견종 사진을 불러오지 못했습니다. 네트워크를 확인해 주세요. ($error)';
    }
    return '견종 사진 네트워크 오류: $error';
  }
}
