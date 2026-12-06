import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'l10n/l10n.dart';
import 'screens/dashboard_screen.dart';
import 'tools/tool_definitions.dart';
import 'services/auth/hucrem_auth_service.dart';
import 'screens/tool_run_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await L10n.init();
  HucremAuthService().ensureTokenReady().catchError((_) => '');
  runApp(const CloneApp());
}

class CloneApp extends StatefulWidget {
  const CloneApp({super.key});

  @override
  State<CloneApp> createState() => _CloneAppState();
}

class _CloneAppState extends State<CloneApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    L10n.addListener(_onLocaleChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    L10n.removeListener(_onLocaleChanged);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    super.didChangeLocales(locales);
    if (locales != null && locales.isNotEmpty) {
      L10n.applyPlatformLocale(locales.first);
    }
  }

  void _onLocaleChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: Locale(L10n.currentLocale),
      supportedLocales: L10n.supportedLocales.map((code) => Locale(code)).toList(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      title: 'Voice Studio AI: Offline Voices',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0D1117),
        colorScheme: const ColorScheme.dark(primary: Color(0xFF58A6FF), secondary: Color(0xFF238636), surface: Color(0xFF161B22), onSurface: Colors.white),
        textTheme: const TextTheme(bodyLarge: TextStyle(color: Colors.white, fontSize: 16), bodyMedium: TextStyle(color: Color(0xFFC9D1D9), fontSize: 14), bodySmall: TextStyle(color: Color(0xFFC9D1D9), fontSize: 12)),
      ),
      home: DashboardScreen(
        appName: 'Voice Studio AI',
        appIcon: 'record_voice_over',
        toolProvider: AppTools.provider,
        toolScreenBuilder: (tool, variant, params) => ToolRunScreen(tool: tool, variant: variant, params: params),
      ),
    );
  }
}

