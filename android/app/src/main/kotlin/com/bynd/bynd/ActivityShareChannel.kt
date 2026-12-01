package com.bynd.bynd

import android.Manifest
import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.ActivityNotFoundException
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID

/** 只处理应用生成的 PNG；缓存文件延迟清理，避免接收应用尚未读取时被删除。 */
class ActivityShareChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "com.bynd.activity/share_image")
    private var pending: Pair<ByteArray, MethodChannel.Result>? = null
    private val permissionCode = 7419

    init {
        channel.setMethodCallHandler { call, result ->
            val bytes = call.argument<ByteArray>("png")
            if (bytes == null || bytes.isEmpty()) {
                result.error("invalid_image", "Missing PNG", null)
            } else when (call.method) {
                "save" -> {
                    if (Build.VERSION.SDK_INT < 29 && activity.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                        if (pending != null) result.error("busy", "Permission request in progress", null)
                        else { pending = bytes to result; activity.requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), permissionCode) }
                    } else save(bytes, result)
                }
                "copy" -> execute(result) {
                    val uri = temporaryUri(bytes)
                    val clipboard = activity.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                    clipboard.setPrimaryClip(ClipData.newUri(activity.contentResolver, "BYND", uri))
                }
                "instagram", "whatsapp" -> execute(result) {
                    val uri = temporaryUri(bytes)
                    val intent = Intent(Intent.ACTION_SEND).apply {
                        type = "image/png"
                        setPackage(if (call.method == "instagram") "com.instagram.android" else "com.whatsapp")
                        putExtra(Intent.EXTRA_STREAM, uri)
                        clipData = ClipData.newUri(activity.contentResolver, "BYND", uri)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    activity.startActivity(intent)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun temporaryUri(bytes: ByteArray): android.net.Uri {
        val directory = File(activity.cacheDir, "activity_share").apply { mkdirs() }
        val cutoff = System.currentTimeMillis() - 24 * 60 * 60 * 1000L
        directory.listFiles()?.filter { it.lastModified() < cutoff }?.forEach { it.delete() }
        val file = File(directory, "${UUID.randomUUID()}.png")
        file.writeBytes(bytes)
        return FileProvider.getUriForFile(activity, "${activity.packageName}.activity_share", file)
    }

    private fun execute(result: MethodChannel.Result, action: () -> Unit) {
        try { action(); result.success(null) }
        catch (error: ActivityNotFoundException) { result.error("target_missing", "App unavailable", null) }
        catch (error: Exception) { result.error("operation_failed", error.message, null) }
    }

    private fun save(bytes: ByteArray, result: MethodChannel.Result) = execute(result) {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, "BYND-${System.currentTimeMillis()}.png")
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            if (Build.VERSION.SDK_INT >= 29) {
                put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/BYND")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
        }
        val resolver = activity.contentResolver
        val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: error("Unable to create image")
        try {
            (resolver.openOutputStream(uri) ?: error("Unable to open image")).use { it.write(bytes) }
            if (Build.VERSION.SDK_INT >= 29) {
                values.clear(); values.put(MediaStore.Images.Media.IS_PENDING, 0)
                if (resolver.update(uri, values, null, null) <= 0) error("Unable to publish image")
            }
        } catch (error: Exception) { resolver.delete(uri, null, null); throw error }
    }

    fun onPermissionResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != permissionCode) return false
        val request = pending ?: return true
        pending = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) save(request.first, request.second)
        else request.second.error("permission_denied", "Storage permission denied", null)
        return true
    }

    fun close() {
        channel.setMethodCallHandler(null)
        pending?.second?.error("cancelled", "Activity closed", null)
        pending = null
    }
}
