import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/tema.dart';
import '../theme/warna.dart';
import '../widgets/hiasan.dart';
import '../widgets/logo.dart';

/// Layar pembuka. Ketuk untuk langsung masuk.
class SplashScreen extends StatefulWidget {
  final Widget nextScreen;

  const SplashScreen({super.key, required this.nextScreen});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
  late final _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
  late final _scale = Tween<double>(
    begin: 0.8,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
  bool _pindah = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2500), _lanjut);
  }

  void _lanjut() {
    if (!mounted || _pindah) return;
    _pindah = true;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => widget.nextScreen,
        transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light.copyWith(systemNavigationBarColor: const Color(0xFF0A3A29)),
    child: GestureDetector(
      onTap: _lanjut,
      child: Scaffold(
        backgroundColor: Warna.hutan,
        body: Column(
          children: [
            Expanded(
              child: Center(
                child: FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(
                    scale: _scale,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        children: [
                          const LogoNyawit(ukuran: 184, alas: Warna.hutan),
                          const SizedBox(height: 20),
                          Text(
                            'Nyawit',
                            style: huruf(46, berat: tebal, warna: Colors.white, tinggi: 1.1),
                          ),
                          const SizedBox(height: 8),
                          Text('Catatan kebun sawitmu', style: huruf(17, warna: Warna.teksHutan)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
              child: SizedBox(
                height: 190,
                child: HiasPelepah(alas: Color(0xFF0A3A29), besar: 2.2, letak: Alignment(0, 0.5)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
