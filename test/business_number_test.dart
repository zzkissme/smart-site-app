// 사업자등록번호 검증 테스트
//
//   1) 10자리 체크섬 — 정상 번호 통과 · 오타 번호 거부
//   2) 입력칸 자동 포맷(000-00-00000)
//   3) 국세청 상태조회(공공데이터포털) — 키가 있을 때 폐업 · 미등록 거부, 통신 실패는 통과
//   4) 사업자 가입 화면에서 번호가 틀리면 가입되지 않는지 (Firebase 없이)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:smart_site_app/business_lookup.dart';
import 'package:smart_site_app/main.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void _phoneSize(WidgetTester tester) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(400, 1400);
  addTearDown(tester.view.reset);
}

/// 국세청 상태조회 응답을 흉내 내는 클라이언트
BusinessRegistryClient _statusClient(
  Map<String, Object?> body, {
  int statusCode = 200,
}) {
  return BusinessRegistryClient(
    serviceKey: 'test-service-key',
    httpClient: MockClient((http.Request request) async {
      return http.Response(
        jsonEncode(body),
        statusCode,
        headers: const <String, String>{
          'content-type': 'application/json; charset=utf-8',
        },
      );
    }),
  );
}

void main() {
  group('체크섬 검증', () {
    test('국세청 규칙을 통과하는 번호는 통과한다', () {
      // 실제 사업자등록번호 예 (삼성전자 124-81-00998)
      expect(isValidBusinessNumber('124-81-00998'), isTrue);
      expect(isValidBusinessNumber('1248100998'), isTrue);
      // 앞 9자리 123456789 의 검증 숫자는 1
      expect(isValidBusinessNumber('1234567891'), isTrue);
    });

    test('오타 · 가짜 번호는 거부한다', () {
      expect(isValidBusinessNumber('123-45-67890'), isFalse);
      expect(isValidBusinessNumber('124-81-00997'), isFalse);
      expect(isValidBusinessNumber('124810099'), isFalse); // 9자리
      expect(isValidBusinessNumber('12481009981'), isFalse); // 11자리
      expect(isValidBusinessNumber(''), isFalse);
    });

    test('입력칸 형식 안내', () {
      expect(validateBusinessNumber(''), '사업자등록번호를 입력해 주세요.');
      expect(validateBusinessNumber('124-81-0099'),
          '사업자등록번호는 10자리 숫자입니다. (예: 124-81-00998)');
      expect(validateBusinessNumber('124-81-00997'),
          '사업자등록번호가 올바르지 않습니다. 숫자를 다시 확인해 주세요.');
      expect(validateBusinessNumber('124-81-00998'), isNull);
    });

    test('하이픈 자동 포맷', () {
      expect(formatBusinessNumber('1248100998'), '124-81-00998');
      expect(formatBusinessNumber('124-81-00998'), '124-81-00998');
      expect(formatBusinessNumber('12481'), '12481');
      expect(businessNumberDigits('124-81-00998'), '1248100998');
    });
  });

  group('국세청 상태조회 (공공데이터포털)', () {
    test('키가 없으면 조회하지 않는다 (체크섬까지만)', () async {
      final BusinessRegistryClient client =
          BusinessRegistryClient(serviceKey: '');
      expect(client.canLookupStatus, isFalse);
      expect(await client.lookupStatus('1248100998'), isNull);
      expect(await verifyBusinessNumber('124-81-00998', registry: client), isNull);
    });

    test('계속사업자는 통과, 폐업 · 미등록은 거부한다', () async {
      final BusinessRegistryClient active = _statusClient(<String, Object?>{
        'status_code': 'OK',
        'data': <Object?>[
          <String, Object?>{
            'b_no': '1248100998',
            'b_stt': '계속사업자',
            'b_stt_cd': '01',
            'tax_type': '부가가치세 일반과세자',
            'end_dt': '',
          },
        ],
      });
      final BusinessStatus? activeStatus = await active.lookupStatus('124-81-00998');
      expect(activeStatus?.isActive, isTrue);
      expect(activeStatus?.taxType, '부가가치세 일반과세자');
      expect(await verifyBusinessNumber('124-81-00998', registry: active), isNull);

      final BusinessRegistryClient closed = _statusClient(<String, Object?>{
        'status_code': 'OK',
        'data': <Object?>[
          <String, Object?>{
            'b_no': '1248100998',
            'b_stt': '폐업',
            'b_stt_cd': '03',
            'end_dt': '2026-01-31',
          },
        ],
      });
      expect(
        await verifyBusinessNumber('124-81-00998', registry: closed),
        contains('폐업한 사업자등록번호입니다'),
      );

      final BusinessRegistryClient unknown = _statusClient(<String, Object?>{
        'status_code': 'OK',
        'data': <Object?>[
          <String, Object?>{
            'b_no': '1248100998',
            'b_stt': '',
            'b_stt_cd': '',
          },
        ],
      });
      expect(
        await verifyBusinessNumber('124-81-00998', registry: unknown),
        contains('국세청에 등록되지 않은'),
      );
    });

    test('통신 오류 · 서버 오류면 조회하지 못한 것으로 보고 가입을 막지 않는다', () async {
      final BusinessRegistryClient broken = BusinessRegistryClient(
        serviceKey: 'test-service-key',
        httpClient: MockClient((http.Request request) async {
          throw http.ClientException('network down');
        }),
      );
      expect(await broken.lookupStatus('1248100998'), isNull);
      expect(await verifyBusinessNumber('124-81-00998', registry: broken), isNull);

      final BusinessRegistryClient serverError =
          _statusClient(<String, Object?>{}, statusCode: 500);
      expect(await serverError.lookupStatus('1248100998'), isNull);
    });
  });

  group('사업자 가입', () {
    test('체크섬이 틀리면 업체가 만들어지지 않는다', () async {
      final AppState state = AppState();
      addTearDown(state.dispose);

      final SignupResult result = await state.createCompanyAccount(
        companyName: '한빛건설',
        ownerName: '김대표',
        businessNumber: '123-45-67890',
        email: 'hb@example.com',
        password: 'hanbit1234',
      );
      expect(result.isSuccess, isFalse);
      expect(result.error, '사업자등록번호가 올바르지 않습니다. 숫자를 다시 확인해 주세요.');
      expect(state.companies.where((Company c) => c.name == '한빛건설'), isEmpty);
    });

    test('번호를 비우면 가입되지 않는다', () async {
      final AppState state = AppState();
      addTearDown(state.dispose);

      final SignupResult result = await state.createCompanyAccount(
        companyName: '한빛건설',
        ownerName: '김대표',
        email: 'hb2@example.com',
        password: 'hanbit1234',
      );
      expect(result.error, '사업자등록번호를 입력해 주세요.');
    });

    test('정상 번호는 숫자 10자리로 업체에 저장된다', () async {
      final AppState state = AppState();
      addTearDown(state.dispose);

      final SignupResult result = await state.createCompanyAccount(
        companyName: '한빛건설',
        ownerName: '김대표',
        businessNumber: '124-81-00998',
        email: 'hb3@example.com',
        password: 'hanbit1234',
      );
      expect(result.isSuccess, isTrue);
      expect(result.company?.businessNumber, '1248100998');
      expect(result.company?.businessNumberLabel, '124-81-00998');
    });
  });

  testWidgets('사업자 가입 화면 — 번호가 틀리면 안내하고, 맞아야 가입된다',
      (WidgetTester tester) async {
    _phoneSize(tester);

    await tester.pumpWidget(const SmartSiteApp());
    await tester.pumpAndSettle();

    await _tap(tester, find.text('회원가입'));
    await tester.enterText(find.byKey(const Key('auth-company-name')), '한빛건설');
    await tester.enterText(find.byKey(const Key('auth-owner-name')), '김대표');

    // 하이픈은 자동으로 붙습니다.
    await tester.enterText(
        find.byKey(const Key('auth-owner-business-number')), '1234567890');
    await tester.pumpAndSettle();
    final TextField businessField = tester.widget<TextField>(
        find.byKey(const Key('auth-owner-business-number')));
    expect(businessField.controller?.text, '123-45-67890');
    expect(find.text('사업자등록번호가 올바르지 않습니다. 숫자를 다시 확인해 주세요.'),
        findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('auth-owner-login-id')), 'hanbit@example.com');
    await tester.enterText(
        find.byKey(const Key('auth-owner-password')), 'hanbit1234');
    await _tap(tester, find.byKey(const Key('auth-owner-submit')));

    // 가입되지 않고 안내만 뜹니다.
    expect(find.text('가입이 완료되었습니다'), findsNothing);
    expect(find.text('123-45-67890'), findsWidgets);

    // 올바른 번호로 바꾸면 가입됩니다.
    await tester.enterText(
        find.byKey(const Key('auth-owner-business-number')), '1248100998');
    await tester.pumpAndSettle();
    expect(find.text('사업자등록번호 확인됨'), findsOneWidget);
    await _tap(tester, find.byKey(const Key('auth-owner-submit')));

    expect(find.text('가입이 완료되었습니다'), findsOneWidget);
    // 발급 화면에 입력한 번호를 확인해 줍니다.
    expect(find.text('124-81-00998'), findsOneWidget);
  });
}
