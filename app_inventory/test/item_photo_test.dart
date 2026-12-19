import 'dart:convert';
import 'package:app_inventory/core/api.dart';
import 'package:app_inventory/core/app_state.dart';
import 'package:app_inventory/production/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'connected_app_test.dart' show MemoryVault;

/// Gallery that hands back real JPEGs: one for the cover picker, two for
/// the multi-picker.
class _Gallery extends ImagePickerPlatform {
  static XFile _jpeg(String name) =>
      XFile.fromData(img.encodeJpg(img.Image(width: 64, height: 48)), name: name, mimeType: 'image/jpeg');

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => _jpeg('kamera.jpg');

  @override
  Future<List<XFile>> getMultiImageWithOptions({MultiImagePickerOptions options = const MultiImagePickerOptions()}) async =>
      [_jpeg('detail-1.jpg'), _jpeg('detail-2.jpg')];
}

/// Admin session against one item; uploads answer file-1, file-2, …
ApiClient _adminApi(Map<String, dynamic> item, List<String> uploads) => ApiClient(
  baseUrl: 'http://localhost:3000',
  client: MockClient((request) async {
    final path = request.url.path.replaceFirst(RegExp(r'/+$'), '');
    dynamic data;
    if (path.endsWith('/auth/session')) {
      data = {
        'profile': {
          'user_id': 'a',
          'full_name': 'Admin Uji',
          'email': 'admin@example.com',
          'role': 'admin',
          'is_active': true,
        },
      };
    } else if (path.endsWith('/api/images') && request.method == 'POST') {
      expect(request.headers['authorization'], 'Bearer admin-token');
      expect(request.headers['content-type'], startsWith('multipart/form-data'));
      final body = latin1.decode(request.bodyBytes);
      expect(body, contains('item-images'));
      final id = 'file-${uploads.length + 1}';
      uploads.add(id);
      return http.Response(jsonEncode({'fileId': id}), 201);
    } else if (path.endsWith('/api/items/item-1') && request.method == 'PATCH') {
      final input = jsonDecode(request.body) as Map<String, dynamic>;
      item
        ..addAll(input)
        ..['image_url'] = input['image_id'] == '' ? '' : '/api/images/${input['image_id']}?bucket=item-images';
      data = {'success': true, 'data': item};
    } else if (path.endsWith('/api/items')) {
      data = [item];
    } else if (path.endsWith('/mobile/workspace')) {
      data = {'activity': [], 'admin_contacts': []};
    } else {
      data = [];
    }
    return http.Response(jsonEncode(data), 200);
  }),
);

void _phone(WidgetTester tester) {
  SharedPreferences.setMockInitialValues({});
  ImagePickerPlatform.instance = _Gallery();
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> _openEditor(WidgetTester tester) async {
  await tester.tap(find.text('Barang').last);
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(RegExp('^Ubah')).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Admin adds a photo to an item; the list shows it from the image endpoint', (tester) async {
    _phone(tester);
    final item = <String, dynamic>{
      'id': 'item-1',
      'name': 'Kamera Tim',
      'category': 'Kamera',
      'quantity_total': 2,
      'quantity_available': 2,
      'is_available': true,
    };
    final uploads = <String>[];
    final api = _adminApi(item, uploads);
    final state = AppState(api: api, vault: MemoryVault()..token = 'admin-token');
    await tester.pumpWidget(ConnectedScitechApp(state: state));
    await tester.pumpAndSettle();

    await _openEditor(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('Pilih foto barang')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan barang'));
    await tester.tap(find.text('Simpan barang'));
    await tester.pumpAndSettle();

    expect(uploads, ['file-1'], reason: 'the picked photo is uploaded once');
    expect(item['image_id'], 'file-1', reason: 'the item is saved with the uploaded photo');
    // Photos decode at their shown size, so the network image may be wrapped
    // in a ResizeImage.
    final shown = tester
        .widgetList<Image>(find.byType(Image))
        .map((i) => i.image is ResizeImage ? (i.image as ResizeImage).imageProvider : i.image)
        .whereType<NetworkImage>();
    expect(
      shown.where(
        (p) =>
            p.url == 'http://localhost:3000/api/images/file-1?bucket=item-images' &&
            p.headers?['Authorization'] == 'Bearer admin-token',
      ),
      isNotEmpty,
      reason: 'the list loads the photo from the image endpoint with the session token',
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    state.dispose();
    api.close();
  });

  testWidgets('Admin removes one description photo and adds two; order is saved', (tester) async {
    _phone(tester);
    final item = <String, dynamic>{
      'id': 'item-1',
      'name': 'Kamera Tim',
      'category': 'Kamera',
      'quantity_total': 2,
      'quantity_available': 2,
      'is_available': true,
      'gallery_image_ids': ['old-1', 'old-2'],
    };
    final uploads = <String>[];
    final api = _adminApi(item, uploads);
    final state = AppState(api: api, vault: MemoryVault()..token = 'admin-token');
    await tester.pumpWidget(ConnectedScitechApp(state: state));
    await tester.pumpAndSettle();

    await _openEditor(tester);
    await tester.scrollUntilVisible(find.text('2/8'), 200, scrollable: find.byType(Scrollable).first);
    // The photo row scrolls sideways; bring the whole group up in the page.
    await tester.scrollUntilVisible(find.text('Foto deskripsi'), 120, scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -160));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus foto 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('^Tambah foto deskripsi')));
    await tester.pumpAndSettle();
    expect(find.text('3/8'), findsOneWidget);
    await tester.ensureVisible(find.text('Simpan barang'));
    await tester.tap(find.text('Simpan barang'));
    await tester.pumpAndSettle();

    expect(uploads, ['file-1', 'file-2'], reason: 'only the two new photos are uploaded');
    expect(item['gallery_image_ids'], ['old-2', 'file-1', 'file-2'], reason: 'kept photo first, new ones in pick order');
    expect(item['image_id'], '', reason: 'the cover stays empty');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    state.dispose();
    api.close();
  });
}
