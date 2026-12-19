package com.bynd.bynd.ble

/** Scalar extraction kept compatible with JCVital/device_info_value.dart. */
internal object BandDeviceIdentity {
    fun find(node: Any?, keys: Set<String>): String? {
        when (node) {
            is Map<*, *> -> {
                for ((key, value) in node) {
                    val normalized = key.toString().filter { it.isLetter() }.lowercase()
                    if (normalized in keys) scalar(value)?.let { return it }
                }
                for (value in node.values) find(value, keys)?.let { return it }
            }
            is Iterable<*> -> for (value in node) find(value, keys)?.let { return it }
        }
        return null
    }

    private fun scalar(value: Any?): String? = when (value) {
        is String -> value.trim().takeIf { it.isNotEmpty() }
        is Number -> value.toString()
        is Map<*, *>, is Iterable<*> -> find(value, setOf("data", "value"))
        else -> null
    }

    private val macPattern = Regex("(?:[0-9A-F]{12}|(?:[0-9A-F]{2}:){5}[0-9A-F]{2}|(?:[0-9A-F]{2}-){5}[0-9A-F]{2})")

    private fun canonical(value: String): String {
        val serial = value.trim()
        val upper = serial.uppercase()
        return if (macPattern.matches(upper)) upper.replace(":", "").replace("-", "") else serial
    }

    fun serial(info: Map<String, Any?>): String? {
        find(info, setOf("serialnumber"))?.let { return it }
        val mac = find(info, setOf("macaddress", "devicemacaddress")) ?: return null
        val key = canonical(mac)
        return mac.takeIf { key.matches(Regex("[0-9A-F]{12}")) && key != "000000000000" && key != "FFFFFFFFFFFF" }
    }

    fun firmware(info: Map<String, Any?>): String? =
        find(info, setOf("firmwareversion", "deviceversion", "version"))

    fun matches(expected: String, actual: String): Boolean {
        val key = canonical(expected)
        return key.isNotEmpty() && key == canonical(actual)
    }
}
