package com.example.voice_assistant

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.WindowManager

class LockScreenOverlayActivity : Activity() {
    companion object {
        private const val TAG = "LockScreenOverlayAct"

        fun createIntent(context: Context): Intent {
            return Intent(context, LockScreenOverlayActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS or
                        Intent.FLAG_ACTIVITY_NO_ANIMATION
                )
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.d(TAG, "onCreate")
        prepareWindow()
        showOverlay()
        scheduleFinish()
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        Log.d(TAG, "onNewIntent")
        showOverlay()
        scheduleFinish()
    }

    private fun prepareWindow() {
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
    }

    private fun showOverlay() {
        Log.d(TAG, "showOverlay")
        FloatingOverlayService.instance?.showFloatingUI()
    }

    private fun scheduleFinish() {
        Log.d(TAG, "scheduleFinish")
        window.decorView.postDelayed({ finishWithoutAnimation() }, 300)
    }

    private fun finishWithoutAnimation() {
        Log.d(TAG, "finishWithoutAnimation")
        finish()
        overridePendingTransition(0, 0)
    }
}
