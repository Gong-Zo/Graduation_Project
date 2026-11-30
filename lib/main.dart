/// 앱 진입점. 기기 로그인 저장소를 열고 AuthGate로 화면을 고른다.
/// 디버그 빌드에서는 테스트 계정으로 바로 들어가 홈을 볼 수 있다.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'auth/auth_controller.dart';
import 'auth/auth_scope.dart';
import 'auth/auth_service.dart';
import 'auth/auth_store.dart';
import 'auth/petbefore_api.dart';
import 'ui/auth/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // kDebugMode일 때만 테스트 계정 자동 로그인. 릴리스에서는 실제 로그인 흐름.
  final auth = AuthController(
    AuthService(LocalAuthStore(), api: PetbeforeApi.instance),
    autoLoginTestAccount: kDebugMode,
  );
  await auth.bootstrap();
  runApp(MainApp(auth: auth));
}

/// 슬현 테마 + 하민 AuthScope. 홈은 AuthGate가 세션에 따라 고른다.
class MainApp extends StatelessWidget {
  const MainApp({super.key, required this.auth});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: auth,
      child: MaterialApp(
        title: '펫비포',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF438FB8)),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF3F8FC),
          focusColor: const Color(0xFFEAF5FB),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFF3F8FC),
            surfaceTintColor: Colors.transparent,
            centerTitle: false,
          ),
          inputDecorationTheme: const InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
              borderSide: BorderSide(color: Color(0xFFE2ECF2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
              borderSide: BorderSide(color: Color(0xFFE2ECF2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
              borderSide: BorderSide(color: Color(0xFF438FB8), width: 1.5),
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          dialogTheme: DialogThemeData(
            backgroundColor: const Color(0xFFFCFEFF),
            surfaceTintColor: Colors.transparent,
            shadowColor: const Color(0xFF263B4D).withValues(alpha: 0.16),
            elevation: 16,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
              side: const BorderSide(color: Color(0xFFE2EDF3)),
            ),
            titleTextStyle: const TextStyle(
              color: Color(0xFF263B4D),
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
            contentTextStyle: const TextStyle(
              color: Color(0xFF5F7787),
              fontSize: 15,
              height: 1.45,
            ),
          ),
        ),
        builder: (context, child) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        scrollBehavior: const _IosScrollBehavior(),
        home: const AuthGate(),
      ),
    );
  }
}

class _IosScrollBehavior extends MaterialScrollBehavior {
  const _IosScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
