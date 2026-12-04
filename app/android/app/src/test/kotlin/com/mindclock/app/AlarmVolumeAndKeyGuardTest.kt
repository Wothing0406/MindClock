package com.mindclock.app

import android.view.KeyEvent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AlarmVolumeAndKeyGuardTest {
    @Test
    fun raisesMutedOrLowAlarmStreamToAtLeast70Percent() {
        assertEquals(5, AlarmRingService.computeMinimumSafeAlarmVolume(0, 7))
        assertEquals(5, AlarmRingService.computeMinimumSafeAlarmVolume(2, 7))
        assertEquals(6, AlarmRingService.computeMinimumSafeAlarmVolume(6, 7))
        assertEquals(11, AlarmRingService.computeMinimumSafeAlarmVolume(0, 15))
        assertEquals(11, AlarmRingService.computeMinimumSafeAlarmVolume(4, 15))
        assertEquals(14, AlarmRingService.computeMinimumSafeAlarmVolume(14, 15))
        assertEquals(0, AlarmRingService.computeMinimumSafeAlarmVolume(0, 0))
    }

    @Test
    fun guardsVolumeAndBackKeysWhileLeavingPowerKeyToOs() {
        assertTrue(AlarmRingActivity.shouldConsumeHardKeyWhileRinging(KeyEvent.KEYCODE_VOLUME_DOWN))
        assertTrue(AlarmRingActivity.shouldConsumeHardKeyWhileRinging(KeyEvent.KEYCODE_VOLUME_UP))
        assertTrue(AlarmRingActivity.shouldConsumeHardKeyWhileRinging(KeyEvent.KEYCODE_VOLUME_MUTE))
        assertTrue(AlarmRingActivity.shouldConsumeHardKeyWhileRinging(KeyEvent.KEYCODE_BACK))
        assertFalse(AlarmRingActivity.shouldConsumeHardKeyWhileRinging(KeyEvent.KEYCODE_POWER))
        assertFalse(AlarmRingActivity.shouldConsumeHardKeyWhileRinging(KeyEvent.KEYCODE_HOME))
    }
}
