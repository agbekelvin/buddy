package com.example.pocket_buddy

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class ScreenReader : AccessibilityService() {
    companion object {
        var instance: ScreenReader? = null
        var snapshot = ""
    }

    override fun onServiceConnected() { instance = this }
    override fun onAccessibilityEvent(event: AccessibilityEvent?) {}
    override fun onInterrupt() {}
    override fun onDestroy() { instance = null; snapshot = ""; super.onDestroy() }

    // Called only when the user taps the bubble.
    fun capture() {
        val out = StringBuilder()
        fun walk(n: AccessibilityNodeInfo?) {
            if (n == null || out.length > 4000 || n.isPassword) return
            (n.text ?: n.contentDescription)?.let { out.appendLine(it) }
            for (i in 0 until n.childCount) walk(n.getChild(i))
        }
        // Skip Buddy's own windows so the app underneath is read.
        val root = windows.mapNotNull { it.root }.firstOrNull { it.packageName?.toString() != packageName } ?: rootInActiveWindow
        if (root?.packageName?.toString() != packageName) walk(root)
        if (out.isNotEmpty()) snapshot = out.toString()
    }
}
