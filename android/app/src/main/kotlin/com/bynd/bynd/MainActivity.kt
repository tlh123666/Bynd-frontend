package com.bynd.bynd

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.ContactsContract.CommonDataKinds.Email
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.bynd.bynd.ble.DeviceManagementChannelHandler

class MainActivity : FlutterActivity() {
    private var devices: DeviceManagementChannelHandler? = null
    private var activityShare: ActivityShareChannel? = null
    private var contacts: MethodChannel? = null
    private var contactResult: MethodChannel.Result? = null
    private val pickContactEmail = 7013

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        devices = DeviceManagementChannelHandler(this).also {
            it.register(flutterEngine.dartExecutor.binaryMessenger)
        }
        activityShare = ActivityShareChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        contacts = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.bynd/community_contacts").also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "pickEmail") {
                    result.notImplemented()
                } else if (contactResult != null) {
                    result.error("busy", null, null)
                } else {
                    contactResult = result
                    try {
                        startActivityForResult(Intent(Intent.ACTION_PICK).setType(Email.CONTENT_TYPE), pickContactEmail)
                    } catch (_: ActivityNotFoundException) {
                        contactResult = null
                        result.error("contacts_unavailable", null, null)
                    }
                }
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickContactEmail) return
        val result = contactResult ?: return
        contactResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            val address = contentResolver.query(uri, arrayOf(Email.ADDRESS), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0) else null
            }
            if (address.isNullOrBlank()) result.error("contact_email_missing", null, null)
            else result.success(address)
        } catch (_: SecurityException) {
            result.error("contacts_unavailable", null, null)
        } catch (_: IllegalArgumentException) {
            result.error("contacts_unavailable", null, null)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        if (activityShare?.onPermissionResult(requestCode, grantResults) == true) return
        if (devices?.onRequestPermissionsResult(requestCode, permissions, grantResults) == true) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        contacts?.setMethodCallHandler(null)
        contacts = null
        contactResult?.success(null)
        contactResult = null
        activityShare?.close()
        activityShare = null
        devices?.close()
        devices = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
