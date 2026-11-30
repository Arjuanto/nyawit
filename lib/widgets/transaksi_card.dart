import 'package:flutter/material.dart';
import '../theme/warna.dart';

/// List card shared by Panen and Pengeluaran.
class TransaksiCard extends StatelessWidget {
  final IconData icon;
  final MaterialColor warna;
  final String judul;
  final String nominal;
  final List<(IconData, String)> info;
  final VoidCallback? onTap;
  final VoidCallback? onHapus;
  final Widget? footer;

  const TransaksiCard({
    super.key,
    required this.icon,
    required this.warna,
    required this.judul,
    required this.nominal,
    required this.info,
    this.onTap,
    this.onHapus,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final redup = theme.colorScheme.onSurfaceVariant;
    final aksen = warnaTeks(context, warna);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 12, onHapus != null ? 4 : 12, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: warna.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: aksen, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                judul,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(nominal, style: TextStyle(fontWeight: FontWeight.bold, color: aksen, fontSize: 14)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 12,
                          runSpacing: 2,
                          children: [
                            for (final (ikon, teks) in info)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(ikon, size: 13, color: redup),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(teks, style: TextStyle(fontSize: 12, color: redup), overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (onHapus != null)
                    IconButton(
                      tooltip: 'Hapus',
                      icon: Icon(Icons.delete_outline, size: 20, color: redup),
                      onPressed: onHapus,
                    ),
                ],
              ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 8),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tinted summary strip above a filtered list: label/value columns.
class RingkasanBar extends StatelessWidget {
  final MaterialColor warna;
  final List<(String, String)> item;

  const RingkasanBar({super.key, required this.warna, required this.item});

  @override
  Widget build(BuildContext context) {
    final aksen = warnaTeks(context, warna);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final (label, nilai) in item)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11, color: aksen)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(nilai, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: aksen)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
