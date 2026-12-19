package com.bynd.bynd.ble

/** Tracks V8's end markers and continuation requests for a single sync. */
internal class BandHistoryRead(private val requestedStreams: Set<String>) {
    private val remaining = requestedStreams.associateWith { 0 }.toMutableMap()

    private val finished = mutableSetOf<String>()
    val completedStreams: Set<String> get() = finished
    val current: String? get() = remaining.keys.firstOrNull()
    val exhausted: Boolean get() = remaining.isEmpty()

    fun skipCurrent() {
        current?.let { remaining.remove(it) }
    }

    val complete: Boolean
        get() = finished.size == requestedStreams.size

    fun receivePage(stream: String, ended: Boolean): Boolean {
        if (stream != current) return false
        val previous = remaining[stream] ?: return false
        if (ended) {
            finished.add(stream)
            remaining.remove(stream)
            return false
        }
        val count = previous + 1
        remaining[stream] = count
        // This is the continuation boundary used by the V8 Android demo.
        return count % 50 == 0
    }
}
