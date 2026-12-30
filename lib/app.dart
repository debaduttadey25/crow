import 'package:material_ui/material_ui.dart';

import 'core/navigation/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'data/app_settings.dart';

/// Root widget for Crow's Cache.
class CrowsCacheApp extends StatelessWidget {
  const CrowsCacheApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return AppSettingsScope(
      settings: settings,
      child: MaterialApp(
        title: "Crow's Cache",
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        initialRoute: AppRoutes.landing,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
