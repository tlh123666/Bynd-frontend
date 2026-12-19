package com.bynd.bynd.ble

import android.bluetooth.BluetoothGattCharacteristic as Gatt

internal object BandGatt {
    fun writeType(properties: Int): Int? = when {
        properties and Gatt.PROPERTY_WRITE != 0 -> Gatt.WRITE_TYPE_DEFAULT
        properties and Gatt.PROPERTY_WRITE_NO_RESPONSE != 0 -> Gatt.WRITE_TYPE_NO_RESPONSE
        else -> null
    }

    fun subscription(properties: Int): ByteArray? = when {
        properties and Gatt.PROPERTY_NOTIFY != 0 -> byteArrayOf(1, 0)
        properties and Gatt.PROPERTY_INDICATE != 0 -> byteArrayOf(2, 0)
        else -> null
    }
}
