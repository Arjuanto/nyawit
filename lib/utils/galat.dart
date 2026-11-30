/// True when [e] means the phone's storage is full.
/// File writes report ENOSPC (errno 28); SQLite reports SQLITE_FULL.
bool ruangPenuh(Object e) {
  final t = e.toString().toLowerCase();
  return t.contains('no space left') || t.contains('errno = 28') || t.contains('enospc') ||
      t.contains('sqlite_full') || t.contains('disk is full');
}

/// Turns a raw error into text a user can act on; unknown errors pass through as-is.
String pesanGalat(Object e) {
  if (e is FormatException) return e.message;
  if (ruangPenuh(e)) {
    return 'Ruang penyimpanan HP penuh. Hapus beberapa foto, video, aplikasi, '
        'atau backup lama di HP, lalu coba lagi.';
  }
  return e.toString();
}
