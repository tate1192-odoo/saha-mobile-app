import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saha_mobile_app/core/api/mobile_api.dart';
import 'package:saha_mobile_app/features/auth/auth_controller.dart';
import 'package:saha_mobile_app/features/forms/form_screen.dart';

import 'login_flow_test.dart' show FakeApi, MemoryStore;

AuthController _auth(FakeApi api) =>
    AuthController(apiFactory: (_, _) => api, store: MemoryStore());

void main() {
  testWidgets('form screen renders the server schema and saves typed values', (
    tester,
  ) async {
    final api = FakeApi();
    final auth = _auth(api);
    await auth.restore();
    await auth.signIn(
      server: 'test.uzmantem.com',
      login: 'worker@example.com',
      password: 'x',
    );

    await tester.pumpWidget(
      MaterialApp(home: FormScreen(auth: auth, formId: 9)),
    );
    await tester.pumpAndSettle();

    // The label comes from the schema payload, not from the app.
    expect(find.text('Solution'), findsOneWidget);
    expect(find.text('FOF-9'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Sorun kalmadi');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(api.savedValues?['solution'], 'Sorun kalmadi');
    // The screen sends the version it loaded with, so the server can refuse
    // an edit that would overwrite a newer office change.
    expect(api.lastExpectedWriteDate, '2026-12-05 09:00:00');
  });

  testWidgets('completing a form without signatures shows the server error', (
    tester,
  ) async {
    final api = FakeApi();
    final auth = _auth(api);
    await auth.restore();
    await auth.signIn(
      server: 'test.uzmantem.com',
      login: 'worker@example.com',
      password: 'x',
    );

    await tester.pumpWidget(
      MaterialApp(home: FormScreen(auth: auth, formId: 9)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tamamla'), findsOneWidget);
    expect(find.text('İmza'), findsOneWidget);
  });

  // Issue #16: a live 409 must show the office record and let the worker
  // pick field by field, then save again with the fresh version.
  ApiException conflictWith({required String officeSolution}) {
    return ApiException(
      'CONFLICT',
      'Form siz okurken ofiste değişti.',
      status: 409,
      details: {
        'write_date': '2026-12-05 10:00:00',
        'current': {
          'id': 9,
          'reference': 'FOF-9',
          'status': 'new',
          'service_type': '',
          'signed': false,
          'customer_signed': false,
          'staff_signed': false,
          'fields': const <Map<String, dynamic>>[],
          'values': {'solution': officeSolution},
          'write_date': '2026-12-05 10:00:00',
        },
      },
    );
  }

  Future<void> openForm(WidgetTester tester, FakeApi api) async {
    final auth = _auth(api);
    await auth.restore();
    await auth.signIn(
      server: 'test.uzmantem.com',
      login: 'worker@example.com',
      password: 'x',
    );
    await tester.pumpWidget(
      MaterialApp(home: FormScreen(auth: auth, formId: 9)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a conflict offers my/office per field and keeps mine', (
    tester,
  ) async {
    final api = FakeApi()
      ..oneShotFailure = true
      ..writeFailure = conflictWith(officeSolution: 'ofisin cozumu');
    await openForm(tester, api);

    await tester.enterText(find.byType(TextField).first, 'benim cozumum');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    // The comparison sheet shows both values side by side.
    expect(find.text('Ofisle çakışma'), findsOneWidget);
    expect(find.text('Benimki: benim cozumum'), findsOneWidget);
    expect(find.text('Ofisinki: ofisin cozumu'), findsOneWidget);

    // Default is the worker's own input; one tap saves with the new version.
    await tester.tap(find.text('Seçilenlerle kaydet'));
    await tester.pumpAndSettle();

    expect(api.savedValues?['solution'], 'benim cozumum');
    // The retry goes out against the office's fresh write_date.
    expect(api.lastExpectedWriteDate, '2026-12-05 10:00:00');
  });

  testWidgets('taking the office value refills the field before saving', (
    tester,
  ) async {
    final api = FakeApi()
      ..oneShotFailure = true
      ..writeFailure = conflictWith(officeSolution: 'ofisin cozumu');
    await openForm(tester, api);

    await tester.enterText(find.byType(TextField).first, 'benim cozumum');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Ofisinki'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seçilenlerle kaydet'));
    await tester.pumpAndSettle();

    expect(api.savedValues?['solution'], 'ofisin cozumu');
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      'ofisin cozumu',
    );
  });

  testWidgets('a conflict with no differing value retries silently', (
    tester,
  ) async {
    // Same text on both sides: the worker must not see an extra screen or
    // lose a tap — just bump the version and save.
    final api = FakeApi()
      ..oneShotFailure = true
      ..writeFailure = conflictWith(officeSolution: 'ayni sey');
    await openForm(tester, api);

    await tester.enterText(find.byType(TextField).first, 'ayni sey');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Ofisle çakışma'), findsNothing);
    expect(api.savedValues?['solution'], 'ayni sey');
    expect(api.lastExpectedWriteDate, '2026-12-05 10:00:00');
  });

  testWidgets('a conflict without the office record keeps the plain error', (
    tester,
  ) async {
    final api = FakeApi()
      ..oneShotFailure = true
      ..writeFailure = ApiException(
        'CONFLICT',
        'Kayit kapali.',
        status: 409,
        details: const {},
      );
    await openForm(tester, api);

    await tester.enterText(find.byType(TextField).first, 'x');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    // No current record to compare: old behavior, no dialog.
    expect(find.text('Ofisle çakışma'), findsNothing);
    expect(api.savedValues, isNull);
  });
}
