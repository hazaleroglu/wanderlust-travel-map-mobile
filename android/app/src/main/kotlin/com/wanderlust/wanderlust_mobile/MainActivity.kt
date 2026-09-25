package com.wanderlust.wanderlust_mobile

import android.view.InputDevice
import android.view.MotionEvent
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun dispatchGenericMotionEvent(event: MotionEvent): Boolean {
        if (event.isSecondaryMouseEvent()) return true
        return super.dispatchGenericMotionEvent(event)
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.isSecondaryMouseEvent()) return true
        return super.dispatchTouchEvent(event)
    }

    private fun MotionEvent.isSecondaryMouseEvent(): Boolean {
        val isMouse = source and InputDevice.SOURCE_MOUSE == InputDevice.SOURCE_MOUSE
        val usesSecondaryButton =
            buttonState and MotionEvent.BUTTON_SECONDARY != 0 ||
                actionButton == MotionEvent.BUTTON_SECONDARY
        return isMouse && usesSecondaryButton
    }
}
