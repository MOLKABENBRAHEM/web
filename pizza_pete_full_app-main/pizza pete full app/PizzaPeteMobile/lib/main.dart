import 'package:flutter/material.dart';
import 'pizza_pete_theme.dart';
import 'screens/auth_screen.dart';
import 'screens/website_pages.dart';
import 'utils/app_locale.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PizzaPeteLocale.load();
  runApp(const PizzaPeteApp());
}

class PizzaPeteApp extends StatelessWidget {
  const PizzaPeteApp({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: PizzaPeteLocale.changes,
    builder: (context, language, _) => MaterialApp(
        title: "Pizza Pete's",
        debugShowCheckedModeBanner: false,
        theme: PizzaPeteTheme.dark,
        themeMode: ThemeMode.dark,
        builder: (context, child) => Directionality(
          textDirection: language == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        ),
        routes: {
          '/': (_) => const WebsiteHomePage(),
          '/menu': (_) => const WebsiteMenuPage(),
          '/pizza-craft': (_) => const WebsiteCraftPage(),
          '/story': (_) => const WebsiteHomePage(scrollToStory: true),
          '/account': (_) => const WebsiteAccountPage(),
          '/delivery': (_) => const WebsiteDeliveryPage(),
          '/auth': (context) =>
              AuthScreen(onAuthenticated: () => Navigator.of(context).pushReplacementNamed('/account')),
        },
    ),
  );
}
