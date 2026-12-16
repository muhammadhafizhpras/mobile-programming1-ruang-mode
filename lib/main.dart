import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/api_client.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'screens/customer/customer_shell.dart';
import 'services/admin_service.dart';
import 'services/store_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final prefs = await SharedPreferences.getInstance();
  final api = ApiClient(prefs);
  final auth = AuthProvider(api, prefs);
  final cart = CartProvider(prefs);

  // Reaksi terhadap perubahan sesi:
  // - keluar / sesi habis  → keranjang dikosongkan & semua halaman ditutup
  // - admin masuk          → keranjang dikosongkan (admin tidak berbelanja)
  int? lastUserId;
  auth.addListener(() {
    final user = auth.user;
    if (lastUserId != null && user == null) {
      cart.clear();
      customerTab.value = CustomerTabs.home;
      rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    if (user?.isAdmin ?? false) cart.clear();
    lastUserId = user?.id;
  });

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: api),
        Provider(create: (_) => StoreService(api)),
        Provider(create: (_) => AdminService(api)),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: cart),
      ],
      child: const RuangModeApp(),
    ),
  );

  await auth.init();
}
