package com.bynd.bynd.ble

import com.jstyle.blesdkv8.Util.BleSDK
import com.jstyle.blesdkv8.constant.BleConst
import com.jstyle.blesdkv8.constant.DeviceKey
import com.jstyle.blesdkv8.model.AutoMode
import com.jstyle.blesdkv8.model.MyAutomaticHRMonitoring
import com.jstyle.blesdkv8.model.MyPersonalInfo

/** One outstanding request. V8 automatic replies do not echo the requested type. */
internal class BandSetting(
    val read: ByteArray,
    val reply: String,
    val write: ByteArray?,
    val ack: String,
    val fields: Map<String, String>,
) {
    var waitingForAck = write != null

    fun decode(data: Map<String, Any?>): Map<String, Int>? {
        val values = mutableMapOf<String, Int>()
        for ((name, key) in fields) {
            values[name] = data[key]?.toString()?.toIntOrNull() ?: return null
        }
        if (reply == BleConst.GetAutomatic) {
            val allDay = data[DeviceKey.Weeks] == "1-1-1-1-1-1-1" &&
                values["startHour"] == 0 && values["startMinute"] == 0 &&
                values["endHour"] == 23 && values["endMinute"] == 59
            values["allDay"] = if (allDay) 1 else 0
        }
        return values
    }

    companion object {
        fun create(kind: String?, v: Map<String, Int>?): BandSetting {
            fun field(name: String, range: IntRange): Int =
                requireNotNull(v?.get(name)?.takeIf { it in range })
            return when (kind) {
                "profile" -> BandSetting(BleSDK.GetPersonalInfo(), BleConst.GetPersonalInfo,
                    v?.let { BleSDK.SetPersonalInfo(MyPersonalInfo().apply {
                        setSex(field("sex", 0..1))
                        setAge(field("age", 1..120))
                        setHeight(field("height", 80..230))
                        setWeight(field("weight", 25..250))
                        setStepLength(field("stride", 20..160))
                    }) }, BleConst.SetPersonalInfo,
                    mapOf("sex" to DeviceKey.Gender, "age" to DeviceKey.Age,
                        "height" to DeviceKey.Height, "weight" to DeviceKey.Weight,
                        "stride" to DeviceKey.Stride))
                "pressure" -> BandSetting(BleSDK.GetBloodPressureCalibrationValue(),
                    BleConst.GetBloodpressure_calibration, v?.let {
                        val d = field("dia", 30..180)
                        val s = field("sys", 50..245)
                        require(s > d)
                        BleSDK.BloodPressureCalibration(d-10, d+10, s-10, s+10)
                    }, BleConst.SetBloodpressure_calibration,
                    mapOf("minDia" to DeviceKey.MinDiastolicBP, "maxDia" to DeviceKey.MaxDiastolicBP,
                        "minSys" to DeviceKey.MinSystolicBP, "maxSys" to DeviceKey.MaxSystolicBP))
                else -> {
                    val type = when (kind) {
                        "auto1" -> AutoMode.AutoHeartRate
                        "auto2" -> AutoMode.AutoSpo2
                        "auto3" -> AutoMode.AutoTemp
                        "auto4" -> AutoMode.AutoHrv
                        else -> error("Unknown setting")
                    }
                    BandSetting(BleSDK.GetAutomatic(type), BleConst.GetAutomatic, v?.let {
                        val m = field("mode", 0..2)
                        val n = field("interval", 5..60)
                        require(m != 1 && n % 5 == 0)
                        BleSDK.SetAutomaticHRMonitoring(MyAutomaticHRMonitoring().apply {
                            setOpen(m)
                            setWeek(127)
                            setEndHour(23)
                            setEndMinute(59)
                            setTime(n)
                        }, type)
                    }, BleConst.SetAutomatic, mapOf("mode" to DeviceKey.WorkMode,
                        "interval" to DeviceKey.IntervalTime, "startHour" to DeviceKey.StartTime,
                        "startMinute" to DeviceKey.KHeartStartMinter, "endHour" to DeviceKey.EndTime,
                        "endMinute" to DeviceKey.KHeartEndMinter))
                }
            }
        }
    }
}
