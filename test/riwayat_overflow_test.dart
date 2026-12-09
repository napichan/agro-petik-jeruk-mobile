import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_agrowisatajeruk/core/network/api_client.dart';
import 'package:flutter_agrowisatajeruk/features/auth/data/datasources/auth_service.dart';
import 'package:flutter_agrowisatajeruk/features/tickets/presentation/pages/riwayat_page.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('RiwayatPage tidak mengalami right overflow pada layar sempit 320px', (
    tester,
  ) async {
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      await ApiClient.instance.ensureInitialized();
      await ApiClient.instance.clearToken();
    });
    AuthService.instance.currentUser = null;

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MaterialApp(home: RiwayatPage()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.takeException(), isNull);
    expect(find.text('Riwayat Kunjungan'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Dibatalkan'), findsOneWidget);
  });
}
