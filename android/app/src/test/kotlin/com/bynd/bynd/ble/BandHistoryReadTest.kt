package com.bynd.bynd.ble

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class BandHistoryReadTest {
    @Test
    fun continuationCountsOnlyTheRequestedStreamUntilItsEndMarker() {
        for (count in listOf(0, 1, 49, 50, 51, 100, 1000, 10000)) {
            val read = BandHistoryRead(linkedSetOf("sleep", "heart"))
            repeat(count) { index ->
                assertFalse(read.receivePage("heart", ended = true))
                assertEquals((index + 1) % 50 == 0, read.receivePage("sleep", ended = false))
            }
            assertFalse(read.complete)
            assertFalse(read.receivePage("sleep", ended = true))
            assertFalse(read.receivePage("sleep", ended = true))
            assertEquals("heart", read.current)
            assertFalse(read.receivePage("heart", ended = true))
            assertTrue(read.complete)
        }
    }

    @Test
    fun lateAndMissingPagesCannotFinishTheWrongStream() {
        val read = BandHistoryRead(linkedSetOf("total", "detail"))
        read.receivePage("detail", true)
        assertEquals("total", read.current)
        assertTrue(read.completedStreams.isEmpty())
        read.skipCurrent()
        read.receivePage("total", true)
        assertEquals("detail", read.current)
        read.receivePage("detail", true)
        assertTrue(read.exhausted)
        assertFalse(read.complete)
        assertEquals(setOf("detail"), read.completedStreams)
    }

    @Test
    fun onlyRequestedStreamsWithEndMarkersComplete() {
        val read = BandHistoryRead(linkedSetOf("temperature", "dynamicHeartRate"))

        assertFalse(read.receivePage("hrv", ended = true))
        assertFalse(read.receivePage("temperature", ended = true))
        assertEquals(setOf("temperature"), read.completedStreams)
        assertFalse(read.complete)

        assertFalse(read.receivePage("dynamicHeartRate", ended = false))
        assertFalse(read.complete)

        assertFalse(read.receivePage("dynamicHeartRate", ended = true))
        assertTrue(read.complete)
        assertEquals(setOf("dynamicHeartRate", "temperature"), read.completedStreams)
    }

    @Test
    fun continuesAtTheVendorPageBoundaryUntilTheEndMarker() {
        val read = BandHistoryRead(setOf("sleep"))
        repeat(49) { assertFalse(read.receivePage("sleep", ended = false)) }
        assertTrue(read.receivePage("sleep", ended = false))
        assertFalse(read.complete)
        repeat(49) { assertFalse(read.receivePage("sleep", ended = false)) }
        assertFalse(read.receivePage("sleep", ended = true))
        assertTrue(read.complete)
    }
}
