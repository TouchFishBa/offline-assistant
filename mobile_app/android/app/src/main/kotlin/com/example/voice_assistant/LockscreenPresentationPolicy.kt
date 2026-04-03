package com.example.voice_assistant

internal enum class LockscreenPresentationMode {
    OVERLAY,
    NOTIFICATION
}

internal object LockscreenPresentationPolicy {
    fun modeFor(isDeviceLocked: Boolean): LockscreenPresentationMode {
        return if (isDeviceLocked) {
            LockscreenPresentationMode.NOTIFICATION
        } else {
            LockscreenPresentationMode.OVERLAY
        }
    }
}
