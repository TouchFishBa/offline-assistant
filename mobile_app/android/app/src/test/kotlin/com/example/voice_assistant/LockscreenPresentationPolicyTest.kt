package com.example.voice_assistant

import org.junit.Assert.assertEquals
import org.junit.Test

class LockscreenPresentationPolicyTest {
    @Test
    fun `uses notification when device is locked`() {
        assertEquals(
            LockscreenPresentationMode.NOTIFICATION,
            LockscreenPresentationPolicy.modeFor(isDeviceLocked = true)
        )
    }

    @Test
    fun `uses overlay when device is unlocked`() {
        assertEquals(
            LockscreenPresentationMode.OVERLAY,
            LockscreenPresentationPolicy.modeFor(isDeviceLocked = false)
        )
    }
}
