package com.plentv.app.mpv

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The routing this app keeps where mpv-android's GpuVoPolicy decides
 * differently; the library's own rules are its GpuVoPolicyTest's.
 */
class MpvPlayerCoreRoutingTest {
  @Test
  fun `any HDR display keeps HDR video on the plane in every conversion mode`() {
    for (gamma in listOf("pq", "hlg")) {
      for (mode in listOf("auto", "player", "device")) {
        assertFalse(
          "$gamma in $mode",
          MpvPlayerCore.needsToneMapping(gamma, displayHdrSupported = true, conversionMode = mode, sdkInt = 34)
        )
      }
    }
    // The same file on a display without HDR follows the user's mode.
    assertTrue(MpvPlayerCore.needsToneMapping("hlg", displayHdrSupported = false, conversionMode = "player", sdkInt = 34))
  }

  @Test
  fun `HEVC Main 10 without a hardware profile stays with the hardware decoder`() {
    assertFalse(MpvPlayerCore.needsSoftwareDecode("hevc", "Main 10", hardwareHigh10 = false, hardwareAv1 = false))
    // H.264 High 10 without one still goes to software decode up front.
    assertTrue(MpvPlayerCore.needsSoftwareDecode("h264", "High 10", hardwareHigh10 = false, hardwareAv1 = false))
  }

  @Test
  fun `the cheap render tier leaves tone-mapping at mpv's curve`() {
    val mpvDefaults = mapOf("scale" to "lanczos", "cscale" to "", "dscale" to "hermite", "dither" to "fruit", "tone-mapping" to "auto")

    val replaced = MpvPlayerCore.cheapRenderReplacements { mpvDefaults[it] }

    assertEquals(mapOf("scale" to "lanczos", "cscale" to "", "dscale" to "hermite", "dither" to "fruit"), replaced)
  }

  @Test
  fun `the cheap render tier keeps a render option the user set`() {
    val replaced = MpvPlayerCore.cheapRenderReplacements { if (it == "scale") "ewa_lanczossharp" else null }

    assertFalse("scale" in replaced)
  }

  @Test
  fun `video output is settled only with a current surface, no rejection, and 500ms of quiet`() {
    // 1.6.54 §9.4: the 1.6.52 predicate (surface attached, not
    // restoring) read true through a format rejection — issue #38,
    // 08:46:03.050 rejection vs 08:46:03.089 "ready". Each new clause
    // must fail the predicate on its own.
    fun settled(
      audioOnly: Boolean = false,
      videoOutputFailure: Boolean = false,
      hasAttachedRealSurface: Boolean = true,
      videoOutputRestoring: Boolean = false,
      formatRejected: Boolean = false,
      attachedSurfaceGeneration: Long = 3L,
      currentSurfaceGeneration: Long = 3L,
      msSinceSurfaceChange: Long = 1200L
    ) = MpvPlayerCore.isVideoOutputSettled(
      audioOnly = audioOnly,
      videoOutputFailure = videoOutputFailure,
      hasAttachedRealSurface = hasAttachedRealSurface,
      videoOutputRestoring = videoOutputRestoring,
      formatRejected = formatRejected,
      attachedSurfaceGeneration = attachedSurfaceGeneration,
      currentSurfaceGeneration = currentSurfaceGeneration,
      msSinceSurfaceChange = msSinceSurfaceChange
    )

    assertTrue(settled())
    assertTrue("audio-only has no video output to wait for", settled(audioOnly = true))
    assertFalse("an outstanding format rejection fails it", settled(formatRejected = true))
    assertFalse(
      "an attached surface from a superseded generation fails it",
      settled(attachedSurfaceGeneration = 2L)
    )
    assertFalse(
      "a surface change 100ms ago fails it",
      settled(msSinceSurfaceChange = 100L)
    )
    assertTrue(
      "a surface change 600ms ago passes it",
      settled(msSinceSurfaceChange = 600L)
    )
    assertTrue(
      "no surface change ever recorded passes it (nothing to settle)",
      settled(msSinceSurfaceChange = -1L)
    )
    assertFalse("a restoring output fails it", settled(videoOutputRestoring = true))
    assertFalse("no attached surface fails it", settled(hasAttachedRealSurface = false))
    assertFalse("a recorded output failure fails it", settled(videoOutputFailure = true))
  }
}
