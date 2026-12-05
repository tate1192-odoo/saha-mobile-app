import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saha_mobile_app/core/api/models.dart';
import 'package:saha_mobile_app/features/auth/auth_controller.dart';
import 'package:saha_mobile_app/features/jobs/job_detail_screen.dart';

import 'login_flow_test.dart' show FakeApi, MemoryStore;

Future<AuthController> _auth(FakeApi api) async {
  final auth = AuthController(apiFactory: (_, _) => api, store: MemoryStore());
  await auth.restore();
  await auth.signIn(
    server: 'test.uzmantem.com',
    login: 'worker@example.com',
    password: 'x',
  );
  return auth;
}

void main() {
  testWidgets('job detail shows the customer, the work and its forms', (
    tester,
  ) async {
    final auth = await _auth(FakeApi());

    await tester.pumpWidget(
      MaterialApp(home: JobDetailScreen(auth: auth, jobId: 5)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Musteri A'), findsOneWidget);
    expect(find.text('Istanbul'), findsOneWidget);
    expect(find.text('Klorlama yapilacak'), findsOneWidget);
    expect(find.text('pest'), findsOneWidget);
    expect(find.text('Ara'), findsOneWidget);
    expect(find.text('Yol tarifi'), findsOneWidget);

    // The forms section sits below the fold on a phone-sized screen.
    await tester.scrollUntilVisible(find.text('FOF-9'), 200);
    expect(find.text('FOF-9'), findsOneWidget);
  });

  testWidgets('finishing the job from the detail screen closes it', (
    tester,
  ) async {
    final api = FakeApi();
    final auth = await _auth(api);

    await tester.pumpWidget(
      MaterialApp(home: JobDetailScreen(auth: auth, jobId: 5)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bitirdim'), findsOneWidget);

    await tester.tap(find.text('Bitirdim'));
    await tester.pumpAndSettle();

    expect(api.statusCalls, 1);
    expect(api.lastExpectedWriteDate, '2026-12-05 09:00:00');
    expect(find.text('Tamamlandı'), findsOneWidget);
    // Closed jobs are history: the action bar goes away.
    expect(find.text('Bitirdim'), findsNothing);
  });

  testWidgets('a split payload shows customer, service address and contact', (
    tester,
  ) async {
    final original = FakeApi.detail;
    FakeApi.detail = const Job(
      id: 5,
      reference: 'FO/5',
      subject: 'Periyodik ilaçlama',
      status: 'progress',
      customer: JobCustomer(name: 'Musteri A', phone: '0212', address: ''),
      serviceAddress: 'Bağlar Cad. 12, Kadıköy, İstanbul',
      contact: JobContact(
        name: 'Ayşe T.',
        phone: '555 111 22 33',
        email: 'ayse@site.com',
      ),
      latitude: 40.98,
      longitude: 29.03,
    );
    addTearDown(() => FakeApi.detail = original);

    final auth = await _auth(FakeApi());
    await tester.pumpWidget(
      MaterialApp(home: JobDetailScreen(auth: auth, jobId: 5)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Müşteri'), findsOneWidget);
    expect(find.text('Musteri A'), findsOneWidget);
    expect(find.text('Servis Adresi'), findsOneWidget);
    expect(find.text('Bağlar Cad. 12, Kadıköy, İstanbul'), findsOneWidget);
    expect(find.text('Kontak'), findsOneWidget);
    expect(find.text('Ayşe T.'), findsOneWidget);
    expect(find.text('555 111 22 33'), findsOneWidget);
    expect(find.text('ayse@site.com'), findsOneWidget);
  });

  testWidgets('old payloads: the customer address keeps showing', (
    tester,
  ) async {
    // A server that only folds everything into `customer` must not lose the
    // address: displayAddress falls back to it.
    final auth = await _auth(FakeApi());
    await tester.pumpWidget(
      MaterialApp(home: JobDetailScreen(auth: auth, jobId: 5)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Servis Adresi'), findsOneWidget);
    expect(find.text('Istanbul'), findsOneWidget);
    expect(find.text('Yol tarifi'), findsOneWidget);
    // The customer's phone shows under Kontak when there is no contact block.
    expect(find.text('0212'), findsOneWidget);
  });
}
