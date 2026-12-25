import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_config.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/models/asset.dart';
import 'package:itops_mobile/models/asset_event.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/repositories/asset_repository.dart';
import 'package:itops_mobile/repositories/department_repository.dart';
import 'package:itops_mobile/services/api_client.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/in_memory_token_storage.dart';
import '../fakes/sample_assets.dart';

void main() {
  late FakeHttpAdapter adapter;

  ApiClient api(Object? body, [int statusCode = 200]) {
    adapter = FakeHttpAdapter((_) async => jsonResponse(body, statusCode));
    return ApiClient(
      config: const AppConfig(apiBaseUrl: 'https://x', isRelease: false),
      tokenStorage: InMemoryTokenStorage('t'),
      httpClientAdapter: adapter,
    );
  }

  RequestOptions expectRequest(String method, String path) {
    final request = adapter.requests.single;
    expect(request.method, method);
    expect(request.uri.path, '/api/v1/$path');
    return request;
  }

  Matcher throwsType(AppErrorType type) =>
      throwsA(isA<AppException>().having((e) => e.type, 'type', type));

  AssetInput input({Map<String, Object?> specs = const {}}) => AssetInput(
    assetTag: ' A-1 ',
    brand: ' Dell ',
    model: ' X ',
    physicalCondition: PhysicalCondition.good,
    specs: specs,
  );

  group('T15 kodla arama (FR-62)', () {
    List<Map<String, dynamic>> assets() => [
      {...assetListItemJson(id: 1, tag: 'A-00012'), 'serialNumber': 'SN-9'},
      {...assetListItemJson(id: 2, tag: 'B-7'), 'serialNumber': 'A-0001'},
      {...assetListItemJson(id: 3, tag: 'A-0001'), 'serialNumber': null},
    ];

    Future<int?> find(String code) async => (await AssetRepository(
      api(pageJson(assets())),
    ).findByCode(code, inAllAssets: true))?.id;

    test('tam eşleşen alınır, önce etiket sonra seri no', () async {
      expect(await find('A-0001'), 3);
      final query = expectRequest('GET', 'assets').uri.queryParameters;
      expect(query, {'page': '0', 'size': '100', 'q': 'A-0001'});
      expect(await find(' a-0001 '), 3);
      expect(await find('sn-9'), 1);
    });

    test('içinde geçen kayıt açılmaz', () async {
      expect(await find('A-000'), isNull);
      expect(await find('https://x/A-0001'), isNull);
    });

    test('boş ve 100 karakterden uzun kodda istek gitmez', () async {
      for (final code in ['', '   ', 'a' * 101]) {
        expect(await find(code), isNull);
        expect(adapter.requests, isEmpty);
      }
      await find('a' * 100);
      expect(adapter.requests, hasLength(1));
    });

    test('EMPLOYEE için yalnızca kendi cihazlarına bakılır', () async {
      final asset = await AssetRepository(api(assets()))
          .findByCode('A-0001', inAllAssets: false);
      expect(asset!.id, 3);
      expectRequest('GET', 'assets/my');
    });
  });

  test('T02 konum: boşluklar atılır, boş alan null gider (FR-20)', () async {
    final repo = AssetRepository(api(<Object>[], 201));
    var changes = 0;
    repo.changes.addListener(() => changes++);
    await repo.addLocation(5, building: ' B Blok ', floor: '3', note: '  ');
    expect(expectRequest('POST', 'assets/5/locations').data, {
      'building': 'B Blok',
      'floor': '3',
      'room': null,
      'note': null,
    });
    expect(changes, 1);
  });

  test('T02 yaşam döngüsü (FR-21)', () async {
    final events = await AssetRepository(api([assetEventJson('CREATED')]))
        .fetchTimeline(5);
    expectRequest('GET', 'assets/5/timeline');
    expect(events.single.type, AssetEventType.created);
  });

  test('T02 liste: boş arama ve filtre gönderilmez (FR-13)', () async {
    final page = await AssetRepository(
      api(pageJson([assetListItemJson()], total: 41, totalPages: 3)),
    ).fetchAssets(query: '   ');
    final request = expectRequest('GET', 'assets');
    expect(request.uri.queryParameters, {'page': '0', 'size': '20'});
    expect(page.totalElements, 41);
    expect(page.hasNext, isTrue);
  });

  test('T02 liste: arama, durum, kategori ve sayfa birlikte (FR-15)', () async {
    await AssetRepository(api(pageJson([]))).fetchAssets(
      page: 2,
      query: ' dell ',
      status: AssetStatus.inMaintenance,
      categoryId: 4,
    );
    expect(expectRequest('GET', 'assets').uri.queryParameters, {
      'page': '2',
      'size': '20',
      'q': 'dell',
      'status': 'IN_MAINTENANCE',
      'categoryId': '4',
    });
  });

  test('T02 kendi cihazlarım /assets/my ucundan gelir (FR-14)', () async {
    final assets = await AssetRepository(api([assetListItemJson()]))
        .fetchMyAssets();
    expect(expectRequest('GET', 'assets/my').uri.query, isEmpty);
    expect(assets.single.assetTag, 'A-0001');
  });

  test('T02 detay (FR-16)', () async {
    final asset = await AssetRepository(api(assetDetailJson())).fetchAsset(1);
    expectRequest('GET', 'assets/1');
    expect(asset.purchaseId, 42);
  });

  test('T02 ekleme: kategori gider, metinler kırpılır (FR-17)', () async {
    await AssetRepository(api(assetDetailJson(), 201)).createAsset(4, input());
    final body = expectRequest('POST', 'assets').data as Map;
    expect(body['categoryId'], 4);
    expect(body['assetTag'], 'A-1');
    expect(body['brand'], 'Dell');
    expect(body['model'], 'X');
    expect(body['physicalCondition'], 'GOOD');
    expect(body['specs'], isNull);
    expect(body.containsKey('status'), isFalse);
  });

  test('T02 güncelleme bütün düzenlenebilir alanları ve purchaseId\'yi taşır '
      '(FR-18)', () async {
    final asset = AssetDetail.fromJson(assetDetailJson());
    await AssetRepository(api(assetDetailJson()))
        .updateAsset(1, AssetInput.fromDetail(asset));
    expect(expectRequest('PUT', 'assets/1').data, {
      'assetTag': 'A-0001',
      'departmentId': null,
      'purchaseId': 42,
      'brand': 'Dell',
      'model': 'Latitude 5440',
      'serialNumber': 'SN-DL-0001',
      'purchasePrice': 38500.50,
      'warrantyStartDate': '2025-11-20',
      'warrantyEndDate': '2027-11-20',
      'physicalCondition': 'GOOD',
      'notes': 'Çantasıyla verildi',
      'specs': {'computerKind': 'LAPTOP', 'cpu': 'i5', 'ramGb': 16},
    });
  });

  test('T02 değer girilmemiş teknik özellik null gider (FR-17)', () {
    const emptyForms = <Map<String, Object?>>[
      {},
      {'computerKind': null, 'cpu': ' ', 'ramGb': null},
      {'printerType': null, 'color': false, 'duplex': false, 'ipAddress': ''},
      {'deviceType': null, 'portCount': null, 'macAddress': ''},
      {'screenSizeInch': null, 'resolution': '', 'panelType': null},
    ];
    for (final specs in emptyForms) {
      expect(input(specs: specs).toUpdateJson()['specs'], isNull);
    }
  });

  test('T02 yazıcı türü seçilince işaretsiz kutular da gider (FR-17)', () {
    expect(
      input(
        specs: {
          'printerType': 'LASER',
          'color': false,
          'duplex': true,
          'ipAddress': ' 10.0.0.5 ',
        },
      ).toUpdateJson()['specs'],
      {
        'printerType': 'LASER',
        'color': false,
        'duplex': true,
        'ipAddress': '10.0.0.5',
      },
    );
  });

  test('T02 durum değiştirme (FR-19)', () async {
    await AssetRepository(api(assetDetailJson()))
        .changeStatus(1, AssetStatus.faulty);
    expect(expectRequest('PATCH', 'assets/1/status').data, {
      'status': 'FAULTY',
    });
  });

  test('T02 kategori ve aktif departman listeleri (FR-15, FR-17)', () async {
    final categories = await AssetRepository(
      api([
        {'categoryId': 1, 'name': 'Yazıcı', 'specType': 'PRINTER'},
      ]),
    ).fetchCategories();
    expectRequest('GET', 'asset-categories');
    expect(categories.single.specType, SpecType.printer);

    final departments = await DepartmentRepository(
      api([
        {'departmentId': 1, 'name': 'BT', 'active': true},
      ]),
    ).fetchActive();
    expect(expectRequest('GET', 'departments').uri.queryParameters, {
      'active': 'true',
    });
    expect(departments.single.name, 'BT');
  });

  test('T02 okunamayan cevap server hatası olur (NFR-04)', () {
    for (final body in <Object?>[
      null,
      'metin',
      {'x': 1},
      [
        {'x': 1},
      ],
    ]) {
      final repository = AssetRepository(api(body));
      expect(repository.fetchAssets(), throwsType(AppErrorType.server));
      expect(repository.fetchMyAssets(), throwsType(AppErrorType.server));
      expect(repository.fetchAsset(1), throwsType(AppErrorType.server));
      expect(repository.fetchCategories(), throwsType(AppErrorType.server));
    }
  });

  test('T02 403, 404 ve 409 kendi türüyle döner (FR-16, FR-17)', () {
    Map<String, Object> error(int status, String message) => {
      'status': status,
      'message': message,
    };
    expect(
      AssetRepository(api(error(403, 'x'), 403)).fetchAsset(1),
      throwsType(AppErrorType.forbidden),
    );
    expect(
      AssetRepository(api(error(404, 'x'), 404)).fetchAsset(1),
      throwsType(AppErrorType.notFound),
    );
    const duplicate = 'Bu demirbaş etiketi başka bir cihazda kullanılıyor';
    expect(
      AssetRepository(api(error(409, duplicate), 409)).createAsset(1, input()),
      throwsA(
        isA<AppException>()
            .having((e) => e.type, 'type', AppErrorType.conflict)
            .having((e) => e.message, 'message', duplicate),
      ),
    );
  });
}
