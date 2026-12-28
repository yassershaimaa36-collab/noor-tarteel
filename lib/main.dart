import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'screens/main_shell.dart';
import 'services/app_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NoorTarteelApp());
}

class NoorTarteelApp extends StatelessWidget {
  final AppController? controllerOverride;

  const NoorTarteelApp({super.key, this.controllerOverride});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppController>(
      create: (_) {
        final ctrl = controllerOverride ?? AppController();
        if (!ctrl.isInitialized) {
          ctrl.init();
        }
        return ctrl;
      },
      child: MaterialApp(
        title: 'نور الترتيل',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.buildTheme(),
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const _AppBootstrap(),
      ),
    );
  }
}

class _AppBootstrap extends StatelessWidget {
  const _AppBootstrap();

  @override
  Widget build(BuildContext context) {
    final initialized = context.select<AppController, bool>(
      (c) => c.isInitialized,
    );

    if (!initialized) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(
                  'assets/images/app_icon_square.png',
                  width: 112,
                  height: 112,
                  errorBuilder: (_, _, _) => const Text(
                    '🌙',
                    style: TextStyle(fontSize: 64),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'نور الترتيل',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'رحلتك الجميلة مع القرآن والتجويد',
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 24),
              const CircularProgressIndicator(color: AppColors.primary),
            ],
          ),
        ),
      );
    }

    return const MainShell();
  }
}
