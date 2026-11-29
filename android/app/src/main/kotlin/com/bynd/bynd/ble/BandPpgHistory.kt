package com.bynd.bynd.ble

import android.content.Context
import java.text.ParsePosition
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

/** V8 history carries a wall-clock timestamp, without a zone or measurement source. */
internal data class BandPpgWindow(val start: Long, val end: Long) {
    init {
        require(start <= end)
    }

    fun contains(timestamp: Long): Boolean = timestamp in start..end

    companion object {
        fun fromEpoch(start: Long, end: Long, zone: TimeZone): BandPpgWindow {
            val startOffset = zone.getOffset(start)
            val endOffset = zone.getOffset(end)
            // Keep the original band clock even if the phone later changes zone.
            return BandPpgWindow(
                (start + minOf(startOffset, endOffset)) / 1000 * 1000,
                end + maxOf(startOffset, endOffset),
            )
        }

        fun historyTime(timestamp: String?): Long? {
            val text = timestamp?.trim()?.replace('-', '.')?.replace('T', ' ') ?: return null
            if (text.length != 19) return null
            val position = ParsePosition(0)
            val parser = SimpleDateFormat("yyyy.MM.dd HH:mm:ss", Locale.US).apply {
                timeZone = TimeZone.getTimeZone("UTC")
                isLenient = false
            }
            return parser.parse(text, position)?.time?.takeIf { position.index == text.length }
        }

        fun merge(windows: List<BandPpgWindow>): List<BandPpgWindow> {
            val merged = mutableListOf<BandPpgWindow>()
            for (window in windows.sortedBy { it.start }) {
                val previous = merged.lastOrNull()
                if (previous != null && window.start <= previous.end) {
                    merged[merged.lastIndex] = BandPpgWindow(previous.start, maxOf(previous.end, window.end))
                } else {
                    merged.add(window)
                }
            }
            return merged
        }

        fun permitsHrv(timestamp: String?, excluded: List<BandPpgWindow>): Boolean {
            val time = historyTime(timestamp) ?: return false
            return excluded.none { it.contains(time) }
        }
    }
}

/** Persists only time windows, before the band can write any measurement data. */
internal class BandPpgHistory(context: Context) {
    private val storage = context.getSharedPreferences("band_ppg_history", Context.MODE_PRIVATE)

    private fun key(serial: String): String = serial.filter { it.isLetterOrDigit() }.uppercase(Locale.ROOT)

    fun windows(serial: String): List<BandPpgWindow> =
        storage.getStringSet(key(serial), emptySet()).orEmpty().map { stored ->
            BandPpgWindow(stored.substringBefore(':').toLong(), stored.substringAfter(':').toLong())
        }

    fun record(serial: String, previous: List<BandPpgWindow>, window: BandPpgWindow): Boolean {
        val encoded = BandPpgWindow.merge(previous + window).map { "${it.start}:${it.end}" }.toSet()
        return storage.edit().putStringSet(key(serial), encoded).commit()
    }
}
