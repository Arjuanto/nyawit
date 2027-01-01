package com.example.nyawit

import android.app.DownloadManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.ConnectivityManager
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.provider.Settings
import android.util.Log
import android.widget.Toast
import androidx.core.content.IntentCompat
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/** Mengunduh dan memasang rilis baru. Urutannya diatur pembaruan_service.dart. */
class Pembaruan(private val context: Context) {
    private val prefs = context.getSharedPreferences("pembaruan", Context.MODE_PRIVATE)
    private val pengunduh = context.getSystemService(DownloadManager::class.java)

    fun keadaan(versi: String?): Map<String, Any> {
        if (prefs.getString(VERSI, null) != versi) hapusUnduhan()
        return mapOf(
            "unduhan" to unduhan(),
            "izin" to izin(),
            "kuota" to context.getSystemService(ConnectivityManager::class.java).isActiveNetworkMetered,
            "tanpaKetuk" to tanpaKetuk(),
        )
    }

    // Sebelum Android 8, izinnya satu pengaturan untuk semua aplikasi dan ditanyakan layar pemasangnya.
    private fun izin() = Build.VERSION.SDK_INT < 26 || context.packageManager.canRequestPackageInstalls()

    // Xiaomi menolak pemasangan tanpa ketukan. HP lain yang menolak dicatat oleh HasilPasang.
    private fun tanpaKetuk() = Build.VERSION.SDK_INT >= 31 &&
        Build.MANUFACTURER.lowercase() !in listOf("xiaomi", "redmi", "poco") &&
        !prefs.getBoolean(PERLU_KETUK, false)

    fun layarIzin() =
        Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${context.packageName}"))

    fun unduh(versi: String, url: String, kuota: Boolean) {
        hapusUnduhan()
        val id = pengunduh.enqueue(
            DownloadManager.Request(Uri.parse(url))
                .setTitle("Pembaruan Nyawit $versi")
                .setMimeType("application/vnd.android.package-archive")
                .setAllowedOverMetered(kuota)
                .setDestinationInExternalFilesDir(context, null, "pembaruan.apk"),
        )
        prefs.edit().putLong(ID, id).putString(VERSI, versi).apply()
    }

    private fun unduhan(): String {
        val id = prefs.getLong(ID, -1)
        if (id < 0) return "belum"
        val status = pengunduh.query(DownloadManager.Query().setFilterById(id)).use {
            if (it.moveToFirst()) it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS)) else null
        }
        return when (status) {
            DownloadManager.STATUS_SUCCESSFUL -> "siap"
            null, DownloadManager.STATUS_FAILED -> "belum".also { hapusUnduhan() }
            else -> "jalan"
        }
    }

    fun hapusUnduhan() {
        val id = prefs.getLong(ID, -1)
        if (id >= 0) pengunduh.remove(id) // berkasnya ikut terhapus
        prefs.edit().remove(ID).remove(VERSI).apply()
    }

    fun pasang(diam: Boolean) {
        if (diam && !tanpaKetuk() || !izin() || unduhan() != "siap") return
        if (!sedang.compareAndSet(false, true)) return
        thread {
            val pemasang = context.packageManager.packageInstaller
            var sesi = -1
            try {
                val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
                params.setAppPackageName(context.packageName)
                if (diam && Build.VERSION.SDK_INT >= 31) {
                    params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
                }
                sesi = pemasang.createSession(params)
                pemasang.openSession(sesi).use { s ->
                    ParcelFileDescriptor.AutoCloseInputStream(pengunduh.openDownloadedFile(prefs.getLong(ID, -1))).use { apk ->
                        s.openWrite("nyawit.apk", 0, -1).use { tujuan ->
                            apk.copyTo(tujuan)
                            s.fsync(tujuan)
                        }
                    }
                    val kabar = Intent(context, HasilPasang::class.java).putExtra(DIAM, diam)
                    val bendera = PendingIntent.FLAG_UPDATE_CURRENT or
                        if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0 // diisi statusnya oleh Android
                    s.commit(PendingIntent.getBroadcast(context, 0, kabar, bendera).intentSender)
                }
            } catch (e: Exception) {
                Log.w("Nyawit", "Pembaruan gagal dipasang", e)
                if (sesi >= 0) runCatching { pemasang.abandonSession(sesi) }
                sedang.set(false)
            }
        }
    }

    fun perluKetuk() = prefs.edit().putBoolean(PERLU_KETUK, true).apply()

    companion object {
        const val DIAM = "diam"
        private const val ID = "id"
        private const val VERSI = "versi"
        private const val PERLU_KETUK = "perlu_ketuk"

        /** Supaya menutup aplikasi dua kali tidak memulai dua pemasangan. */
        val sedang = AtomicBoolean()
    }
}

/** Menerima hasil pemasangan. Bila berhasil, Android sudah menutup aplikasi lama. */
class HasilPasang : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val diam = intent.getBooleanExtra(Pembaruan.DIAM, false)
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
        if (status == PackageInstaller.STATUS_SUCCESS) return
        Pembaruan.sedang.set(false)
        val pembaruan = Pembaruan(context)
        when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> if (diam) {
                // Aplikasi sudah di belakang, jadi layar konfirmasinya tidak bisa dibuka. Tanyakan lain kali.
                pembaruan.perluKetuk()
                val sesi = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1)
                runCatching { context.packageManager.packageInstaller.abandonSession(sesi) }
            } else {
                IntentCompat.getParcelableExtra(intent, Intent.EXTRA_INTENT, Intent::class.java)
                    ?.let { context.startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
            }
            PackageInstaller.STATUS_FAILURE_ABORTED, PackageInstaller.STATUS_FAILURE_BLOCKED ->
                if (diam) pembaruan.perluKetuk()
            else -> {
                Log.w("Nyawit", "Pembaruan ditolak: $status ${intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)}")
                if (status == PackageInstaller.STATUS_FAILURE_INVALID) pembaruan.hapusUnduhan()
                if (!diam) Toast.makeText(context, "Pembaruan gagal dipasang", Toast.LENGTH_LONG).show()
            }
        }
    }
}
