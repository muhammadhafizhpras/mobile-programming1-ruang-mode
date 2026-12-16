import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:ruang_mode_mobile/app.dart';
import 'package:ruang_mode_mobile/core/api_client.dart';
import 'package:ruang_mode_mobile/providers/auth_provider.dart';
import 'package:ruang_mode_mobile/providers/cart_provider.dart';
import 'package:ruang_mode_mobile/services/admin_service.dart';
import 'package:ruang_mode_mobile/services/store_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('pengunjung tanpa login langsung masuk ke toko', (tester) async {
    await initializeDateFormatting('id_ID');
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(prefs);
    final auth = AuthProvider(api, prefs);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider.value(value: api),
          Provider(create: (_) => StoreService(api)),
          Provider(create: (_) => AdminService(api)),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(create: (_) => CartProvider(prefs)),
        ],
        child: const RuangModeApp(),
      ),
    );
    await auth.init();
    await tester.pump();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Keranjang'), findsOneWidget);
    expect(find.text('Masuk'), findsWidgets);

    // Pengunjung boleh membuka keranjang; akun baru diminta saat checkout
    await tester.tap(find.text('Keranjang'));
    await tester.pump();
    expect(find.text('Keranjang masih kosong'), findsOneWidget);
  });

  testWidgets('keranjang pengunjung meminta masuk saat checkout', (tester) async {
    await initializeDateFormatting('id_ID');
    SharedPreferences.setMockInitialValues({
      'cart_items':
          '[{"product_id":1,"name":"Kaos","price":50000,"image":null,"quantity":2,"stock":5,"size":"M","color":""}]',
    });
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(prefs);
    final auth = AuthProvider(api, prefs);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider.value(value: api),
          Provider(create: (_) => StoreService(api)),
          Provider(create: (_) => AdminService(api)),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(create: (_) => CartProvider(prefs)),
        ],
        child: const RuangModeApp(),
      ),
    );
    await auth.init();
    await tester.pump();

    await tester.tap(find.text('Keranjang'));
    await tester.pump();
    expect(find.text('Masuk untuk checkout'), findsOneWidget);
    expect(find.text('Kaos'), findsOneWidget);
  });
}
