import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'warna.dart';

const sedang = FontWeight.w500;
const tebal = FontWeight.w600;

/// Gaya teks Nyawit.
TextStyle huruf(double ukuran, {FontWeight berat = FontWeight.w400, Color? warna, double tinggi = 1.35}) => TextStyle(
  fontFamily: 'Outfit',
  fontSize: ukuran,
  fontWeight: berat,
  color: warna,
  height: tinggi,
  letterSpacing: 0,
  leadingDistribution: TextLeadingDistribution.even,
);

/// Warna bilah status dan bilah navigasi HP.
SystemUiOverlayStyle gayaSistem(Brightness mode) {
  final gelap = mode == Brightness.dark;
  final ikon = gelap ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: ikon,
    statusBarBrightness: mode,
    systemNavigationBarColor: (gelap ? Warna.gelap : Warna.terang).dasar,
    systemNavigationBarIconBrightness: ikon,
  );
}

ThemeData temaNyawit(Brightness mode) {
  final w = mode == Brightness.dark ? Warna.gelap : Warna.terang;
  final dasar = ThemeData(
    useMaterial3: true,
    brightness: mode,
    fontFamily: 'Outfit',
    colorScheme: ColorScheme.fromSeed(seedColor: Warna.terang.isi, brightness: mode).copyWith(
      primary: w.isi,
      onPrimary: w.diIsi,
      surface: w.dasar,
      onSurface: w.tinta,
      onSurfaceVariant: w.redup,
      error: w.merah,
      onError: w.diMerah,
      outlineVariant: w.garis,
    ),
  );
  return dasar.copyWith(
    scaffoldBackgroundColor: w.dasar,
    iconTheme: IconThemeData(color: w.tinta),
    textTheme: dasar.textTheme.copyWith(
      bodyLarge: huruf(17, warna: w.tinta),
      bodyMedium: huruf(16, warna: w.tinta),
      bodySmall: huruf(14, warna: w.redup),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: w.tinta,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      systemOverlayStyle: gayaSistem(mode),
      titleTextStyle: huruf(18, berat: tebal, warna: w.tinta),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: w.isi,
      selectionColor: w.isi.withValues(alpha: 0.25),
      selectionHandleColor: w.isi,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: w.isi),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: w.pilih,
      contentTextStyle: huruf(15, warna: w.diPilih),
      actionTextColor: mode == Brightness.dark ? const Color(0xFF07553A) : const Color(0xFF8FDDB6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
    ),
  );
}
