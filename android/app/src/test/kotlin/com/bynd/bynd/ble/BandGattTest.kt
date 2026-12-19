package com.bynd.bynd.ble

import android.bluetooth.BluetoothGattCharacteristic as Gatt
import org.junit.Assert.*
import org.junit.Test

class BandGattTest {
    @Test fun usesAdvertisedWriteMode() {
        assertNull(BandGatt.writeType(Gatt.PROPERTY_READ))
        assertEquals(Gatt.WRITE_TYPE_NO_RESPONSE, BandGatt.writeType(Gatt.PROPERTY_WRITE_NO_RESPONSE))
        assertEquals(Gatt.WRITE_TYPE_DEFAULT, BandGatt.writeType(Gatt.PROPERTY_WRITE or Gatt.PROPERTY_WRITE_NO_RESPONSE))
    }

    @Test fun selectsNotificationOrIndication() {
        assertNull(BandGatt.subscription(Gatt.PROPERTY_READ))
        assertArrayEquals(byteArrayOf(2, 0), BandGatt.subscription(Gatt.PROPERTY_INDICATE))
        assertArrayEquals(byteArrayOf(1, 0), BandGatt.subscription(Gatt.PROPERTY_NOTIFY or Gatt.PROPERTY_INDICATE))
    }
}
