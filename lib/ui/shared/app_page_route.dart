/// 슬현 화면 전환. 짧은 페이드+슬라이드로 페이지를 연다.
import 'package:flutter/material.dart';

/// 기능 화면 이동에 쓰는 공통 라우트.
Route<T> appPageRoute<T>({required WidgetBuilder builder}) {
  return PageRouteBuilder<T>(
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final slide = Tween<Offset>(
        begin: const Offset(0.02, 0),
        end: Offset.zero,
      ).animate(curvedAnimation);
      return FadeTransition(
        opacity: curvedAnimation,
        child: SlideTransition(position: slide, child: child),
      );
    },
  );
}
