package com.bynd.bynd.ble

import java.util.TimeZone
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class BandPpgWindowTest {
    @Test
    fun filtersCaptureTimestampsInTheOriginalBandClock() {
        val started = BandPpgWindow.historyTime("2026.11.29 00:00:00")!!
        val window = BandPpgWindow.fromEpoch(
            started - 120_000,
            started + 198_000,
            TimeZone.getTimeZone("Asia/Shanghai"),
        )
        val excluded = listOf(window)

        assertTrue(BandPpgWindow.permitsHrv("2026.11.29 07:57:59", excluded))
        assertFalse(BandPpgWindow.permitsHrv("2026.11.29 07:58:00", excluded))
        assertFalse(BandPpgWindow.permitsHrv("2026.11.29 08:00:30", excluded))
        assertFalse(BandPpgWindow.permitsHrv("2026.11.29 08:03:18", excluded))
        assertTrue(BandPpgWindow.permitsHrv("2026.11.29 08:03:19", excluded))
    }

    @Test
    fun mergesOverlappingAttemptsWithoutBlockingTheGapBetweenCaptures() {
        val windows = BandPpgWindow.merge(listOf(
            BandPpgWindow(5, 10),
            BandPpgWindow(1, 6),
            BandPpgWindow(14, 20),
        ))
        assertEquals(listOf(BandPpgWindow(1, 10), BandPpgWindow(14, 20)), windows)
        assertTrue(windows.none { it.contains(12) })
    }

    @Test
    fun skipsHrvWithoutAValidVendorTimestamp() {
        assertFalse(BandPpgWindow.permitsHrv(null, emptyList()))
        assertFalse(BandPpgWindow.permitsHrv("2026.11.31 08:00:00", emptyList()))
        assertTrue(BandPpgWindow.permitsHrv("2026.11.29 08:00:00", emptyList()))
    }
}
