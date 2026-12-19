package com.bynd.bynd.ble

import com.jstyle.blesdkv8.constant.DeviceKey

/** V8 9.0 names the shared HRV packet ECG even though its opcode is PPG.
 * Keep the sensor unknown unless the older, explicit optical key is present.
 */
internal object BandWaveform {
    private const val LEGACY_PPG = "arrayPpgRawData"
    private val separators = Regex("""[\s,\[\]]+""")

    fun kind(data: Map<String, Any?>): String =
        if (data[DeviceKey.arrayEcgRawData] == null && data[LEGACY_PPG] != null) "ppg" else "unknown"

    fun samples(data: Map<String, Any?>): List<Int> {
        val raw = data[DeviceKey.arrayEcgRawData] ?: data[LEGACY_PPG] ?: return emptyList()
        val result = mutableListOf<Int>()
        for (token in raw.toString().split(separators)) {
            if (token.isEmpty()) continue
            result.add(token.toIntOrNull()?.takeIf { it in 0..0xFFFFFF } ?: return emptyList())
        }
        return result
    }
}
