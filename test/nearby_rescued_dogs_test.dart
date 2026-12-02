/// 추천 견종 보호동물: 전국 공고와 집 근처 시군구 필터.
import 'dart:convert' show jsonEncode, utf8;

import 'package:flutter/material.dart';
import 'package:flutter_application_1/data/abandonment_api_client.dart';
import 'package:flutter_application_1/ui/adoption/nearby_rescued_dogs_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _ok({required Object item}) => jsonEncode({
  'response': {
    'header': {'resultCode': '00', 'resultMsg': 'NORMAL SERVICE.'},
    'body': {
      'items': {'item': item},
    },
  },
});

http.Response _json(Object item) {
  return http.Response.bytes(
    utf8.encode(_ok(item: item)),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  testWidgets('전국에서는 추천 견종만 보이고 집 근처는 그 시군구 공고만 남긴다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final api = AbandonmentApiClient(
      serviceKey: 'test-key',
      client: MockClient((request) async {
        final path = request.url.path;
        if (path.contains('sido_v2')) {
          return _json({'orgCd': '6110000', 'orgdownNm': '서울특별시'});
        }
        if (path.contains('sigungu_v2')) {
          return _json({'orgCd': '3220000', 'orgdownNm': '강남구'});
        }
        if (request.url.queryParameters['upr_cd'] == '6110000') {
          return _json({
            'noticeNo': 'NEAR-1',
            'kindNm': '[개] 푸들',
            'age': '2024(년생)',
            'sexCd': 'F',
            'processState': '보호중',
            'careNm': '강남 보호소',
            'careAddr': '서울특별시 강남구',
            'popfile1': 'https://example.com/near-poodle.jpg',
            'happenDt': '20261120',
          });
        }
        return _json({
          'noticeNo': 'FAR-1',
          'kindNm': '[개] 푸들',
          'age': '2023(년생)',
          'sexCd': 'M',
          'processState': '보호중',
          'careNm': '부산 보호소',
          'careAddr': '부산광역시 해운대구',
          'popfile1': 'https://example.com/far-poodle.jpg',
          'happenDt': '20261118',
        });
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: NearbyRescuedDogsPage(
          englishNames: const ['Poodle'],
          api: api,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Poodle (푸들)'), findsOneWidget);
    expect(find.text('[개] 푸들'), findsOneWidget);
    expect(find.textContaining('부산 보호소'), findsOneWidget);
    expect(find.textContaining('강남 보호소'), findsNothing);

    await tester.tap(find.text('집 근처'));
    await tester.pumpAndSettle();
    expect(find.textContaining('시·군·구를 고른 뒤'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nearbySidoDropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('서울특별시').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nearbySearchButton')));
    await tester.pumpAndSettle();

    expect(find.textContaining('강남 보호소'), findsOneWidget);
    expect(find.textContaining('부산 보호소'), findsNothing);

    await tester.tap(find.text('상세정보'));
    await tester.pumpAndSettle();
    expect(find.text('보호동물 상세정보'), findsOneWidget);
  });
}
