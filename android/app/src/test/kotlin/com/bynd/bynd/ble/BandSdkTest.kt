package com.bynd.bynd.ble

import com.jstyle.blesdkv8.Util.BleSDK
import com.jstyle.blesdkv8.callback.DataListener2301
import com.jstyle.blesdkv8.constant.BleConst
import com.jstyle.blesdkv8.constant.DeviceKey
import org.junit.Assert.*
import org.junit.Test

class BandSdkTest {
    private fun parse(bytes: ByteArray, type: String): Map<String, Any?> {
        var result: Map<String, Any>? = null
        BleSDK.DataParsingWithData(bytes, object : DataListener2301 {
            override fun dataCallback(maps: MutableMap<String, Any>?) { result = maps }
            override fun dataCallback(value: ByteArray?) = Unit
        })
        assertEquals(type, result?.get(DeviceKey.DataType))
        return (result!![DeviceKey.Data] as Map<*, *>).entries.associate { it.key.toString() to it.value }
    }

    @Test fun realtimeHeartRateUsesUnsignedVendorByte() {
        val packet = ByteArray(25)
        packet[0] = BleSDK.RealTimeStep(true, true)[0]
        for (bpm in listOf(0, 20, 138, 250, 255)) {
            packet[21] = bpm.toByte()
            assertEquals(bpm.toString(), parse(packet, BleConst.RealTimeStep)[DeviceKey.HeartRate])
        }
    }

    @Test fun vendorIdentityReplies() {
        val mac = BleSDK.GetDeviceMacAddress()
        byteArrayOf(1, 2, 3, 4, 5, 6).copyInto(mac, 1)
        assertTrue(BandDeviceIdentity.matches("010203040506", BandDeviceIdentity.serial(parse(mac, BleConst.GetDeviceMacAddress))!!))
        val version = BleSDK.GetDeviceVersion()
        byteArrayOf(1, 2, 10, 15).copyInto(version, 1)
        assertEquals("1.2.A.F", BandDeviceIdentity.firmware(parse(version, BleConst.GetDeviceVersion)))
        val battery = BleSDK.GetDeviceBatteryLevel()
        battery[1] = 82
        assertEquals("82", parse(battery, BleConst.GetDeviceBatteryLevel)[DeviceKey.BatteryLevel])
    }

    @Test fun vendorWaveformIsNotProofOfSensorType() {
        val command = BleSDK.setECGRealtimeDuringHRVEnabled(true)
        try {
            val data = parse(byteArrayOf(command[0], -1, 1, 2, 3, -1, -1, -1, 0, 0, 0, 1, 0, 0, 2, 0, 0), BleConst.GetECG)
            assertEquals("255", data[DeviceKey.packetID])
            assertEquals(listOf(0x030201, 0xFFFFFF, 0, 1, 2), BandWaveform.samples(data))
            assertEquals("unknown", BandWaveform.kind(data))
        } finally {
            BleSDK.setECGRealtimeDuringHRVEnabled(false)
        }
    }

    @Test fun legacyAndInvalidWaveforms() {
        val data = mapOf("arrayPpgRawData" to "[1, 2]")
        assertEquals("ppg", BandWaveform.kind(data))
        assertEquals(listOf(1, 2), BandWaveform.samples(data))
        assertTrue(BandWaveform.samples(mapOf(DeviceKey.arrayEcgRawData to "1,xyz,2")).isEmpty())
    }
}
