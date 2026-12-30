package com.example.pocket_buddy

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo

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
        // Read app windows only, not the status bar, notifications or Buddy itself.
        fun wanted(n: AccessibilityNodeInfo): Boolean {
            val name = n.packageName?.toString()
            return name != packageName && name != "com.android.systemui"
        }
        var roots = windows.filter { it.type == AccessibilityWindowInfo.TYPE_APPLICATION }
            .mapNotNull { it.root }.filter { wanted(it) }
        if (roots.isEmpty()) roots = listOfNotNull(rootInActiveWindow?.takeIf { wanted(it) })
        roots.take(2).forEach { walk(it) }
        snapshot = out.toString()
    }
}
