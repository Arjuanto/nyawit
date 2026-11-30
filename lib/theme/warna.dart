import 'package:flutter/material.dart';

/// Status text color (income/expense/warning) readable in both themes.
Color warnaTeks(BuildContext context, MaterialColor warna) =>
    Theme.of(context).brightness == Brightness.dark ? warna.shade300 : warna.shade700;
