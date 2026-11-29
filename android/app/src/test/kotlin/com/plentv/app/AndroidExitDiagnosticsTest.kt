package com.plentv.app

import android.app.ApplicationExitInfo
import java.io.File
import java.nio.file.Files
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AndroidExitDiagnosticsTest {

  @Test
  fun mapsExitReasonsDeterministically() {
    mapOf(
      ApplicationExitInfo.REASON_EXIT_SELF to "exit_self",
      ApplicationExitInfo.REASON_SIGNALED to "signaled",
      ApplicationExitInfo.REASON_LOW_MEMORY to "low_memory",
      ApplicationExitInfo.REASON_CRASH to "crash",
      ApplicationExitInfo.REASON_CRASH_NATIVE to "native_crash",
      ApplicationExitInfo.REASON_ANR to "anr",
      ApplicationExitInfo.REASON_INITIALIZATION_FAILURE to "initialization_failure",
      ApplicationExitInfo.REASON_PERMISSION_CHANGE to "permission_change",
      ApplicationExitInfo.REASON_EXCESSIVE_RESOURCE_USAGE to "excessive_resource_usage",
      ApplicationExitInfo.REASON_USER_REQUESTED to "user_requested",
      ApplicationExitInfo.REASON_USER_STOPPED to "user_requested",
      ApplicationExitInfo.REASON_DEPENDENCY_DIED to "dependency_died",
      ApplicationExitInfo.REASON_FREEZER to "freezer",
      ApplicationExitInfo.REASON_PACKAGE_STATE_CHANGE to "package_state_change",
      ApplicationExitInfo.REASON_PACKAGE_UPDATED to "package_updated",
      ApplicationExitInfo.REASON_OTHER to "other",
      ApplicationExitInfo.REASON_UNKNOWN to "other",
      999 to "other"
    ).forEach { (code, reason) -> assertEquals("code $code", reason, AndroidExitReportMapper.mapReason(code)) }
  }

  @Test
  fun suppressesDuplicateAndReportsNewerRecord() {
    var storedKey: String? = null
    val store = PreviousExitReportStore(
      readDedupeKey = { storedKey },
      persistDedupeKey = { key ->
        storedKey = key
        true
      }
    )
    val first = mappedRecord(timestamp = 100)

    assertNotNull(store.takeIfNew(first))
    assertNull(store.takeIfNew(first))
    assertNotNull(store.takeIfNew(mappedRecord(timestamp = 101)))
  }

  @Test
  fun doesNotReportWhenDedupeKeyCannotBePersisted() {
    val report = mappedRecord(timestamp = 100)
    val store = PreviousExitReportStore(
      readDedupeKey = { null },
      persistDedupeKey = { false }
    )

    assertNull(store.takeIfNew(report))
  }

  @Test
  fun snapshotsPreviousPhaseBeforeMarkingCurrentLaunch() {
    var persistedPhase: String? = "database_ready"
    val store = StartupPhaseStore(
      readPhase = { persistedPhase },
      persistPhase = { phase ->
        persistedPhase = phase
        true
      }
    )

    assertEquals("database_ready", store.previousPhase)
    assertTrue(store.mark(AndroidStartupPhases.NATIVE_ON_CREATE))
    assertEquals("native_on_create", persistedPhase)
    assertEquals("database_ready", store.previousPhase)
  }

  @Test
  fun reportsStartupPhaseCommitFailure() {
    var attempts = 0
    val store = StartupPhaseStore(
      readPhase = { "database_ready" },
      persistPhase = {
        attempts++
        false
      }
    )

    assertFalse(store.mark("first_frame"))
    assertEquals(1, attempts)
    assertEquals("database_ready", store.previousPhase)
  }

  @Test
  fun acceptsOnlyFixedStartupPhaseVocabulary() {
    val written = mutableListOf<String>()
    val store = StartupPhaseStore(
      readPhase = { null },
      persistPhase = {
        written += it
        true
      }
    )
    val phases = listOf(
      "native_on_create",
      "dart_main",
      "runApp",
      "first_frame",
      "database_open_started",
      "database_ready",
      "credentials_loaded",
      "binding_started",
      "binding_settled",
      "main_screen"
    )

    phases.forEach { phase -> assertTrue(store.mark(phase)) }
    assertEquals(phases, written)
    assertFalse(store.mark("server_name"))
    assertEquals(phases, written)
  }

  @Test
  fun attachesPhaseWithoutChangingExitDedupeKey() {
    val firstFrame = mappedRecord(timestamp = 100, startupPhase = "first_frame")
    val mainScreen = mappedRecord(timestamp = 100, startupPhase = "main_screen")
    val invalid = mappedRecord(timestamp = 100, startupPhase = "profile-name")

    assertEquals(firstFrame.dedupeKey, mainScreen.dedupeKey)
    assertEquals("first_frame", firstFrame.toMap()["startupPhase"])
    assertEquals("main_screen", mainScreen.toMap()["startupPhase"])
    assertNull(invalid.startupPhase)
    assertFalse(invalid.toMap().containsKey("startupPhase"))
  }

  @Test
  fun dedupeKeyUsesStableMappedFieldsWithoutBeingReported() {
    val first = mappedRecord(timestamp = 100)
    val same = mappedRecord(timestamp = 100)
    val newer = mappedRecord(timestamp = 101)

    assertEquals(first.dedupeKey, same.dedupeKey)
    assertNotEquals(first.dedupeKey, newer.dedupeKey)
    assertEquals(
      setOf("reason", "status", "importance", "timestamp", "deviceModel", "apiLevel", "abi", "lowRam"),
      first.toMap().keys
    )
    assertFalse(first.toMap().containsKey("dedupeKey"))
    assertFalse(first.toMap().containsKey("processName"))
  }

  @Test
  fun masksExitDescriptionToFixedCharactersWithoutIdentifiers() {
    val sanitize = AndroidExitReportMapper::sanitizeDescription
    assertEquals(
      "[FORCE STOP] stop <pkg> due to from pid #",
      sanitize("[FORCE STOP] stop com.plentv.app due to from pid 6092")
    )
    assertEquals(
      "excessive cpu # during # dur=# limit=#",
      sanitize("excessive cpu 1234 during 300000 dur=300000 limit=2")
    )
    assertEquals("kill server", sanitize("kill\u0000 ü\n server"))
    assertNull(sanitize("ü\u0000"))
    assertNull(sanitize(null))
    assertEquals(120, sanitize("a".repeat(500))!!.length)
  }

  @Test
  fun reportsDescriptionAndOnlyPlausibleMemoryFigures() {
    val mapped = AndroidExitReportMapper.map(
      record = HistoricalExitRecord(
        reason = 3,
        status = 0,
        importance = 400,
        timestamp = 100,
        description = "too many cached",
        pssKb = 204_800,
        rssKb = 0
      ),
      deviceModel = "NVIDIA Shield",
      apiLevel = 35,
      abi = "arm64-v8a",
      lowRam = false
    ).toMap()

    assertEquals("too many cached", mapped["description"])
    assertEquals(204_800L, mapped["pssKb"])
    assertFalse(mapped.containsKey("rssKb"))
  }

  @Test
  fun sanitizesDeviceFieldsWithoutAcceptingArbitraryAbiValues() {
    val mapped = AndroidExitReportMapper.map(
      record = HistoricalExitRecord(reason = 6, status = 0, importance = 100, timestamp = 100),
      deviceModel = "  Shield\u0000   Pro  ",
      apiLevel = 35,
      abi = "user-supplied",
      lowRam = false
    )

    assertEquals("Shield Pro", mapped.deviceModel)
    assertEquals("unknown", mapped.abi)
  }

  @Test
  fun mapsOnlyFixedRuntimeDiagnosticFields() {
    val mapped = AndroidExitReportMapper.map(
      record = HistoricalExitRecord(reason = 5, status = 0, importance = 100, timestamp = 100),
      deviceModel = "NVIDIA Shield",
      apiLevel = 35,
      abi = "arm64-v8a",
      lowRam = false,
      runtime = RuntimeDiagnosticSnapshot(
        codecContext = "audio:truehd",
        channelCount = 8,
        sampleRate = 48000,
        selectedDecoder = "c2.android.truehd.decoder",
        passthroughEnabled = true,
        downmixEnabled = false,
        normalizationEnabled = false,
        uiState = "player"
      )
    ).toMap()

    assertEquals("audio:truehd", mapped["codecContext"])
    assertEquals(8, mapped["channelCount"])
    assertEquals(48000, mapped["sampleRate"])
    assertEquals("c2.android.truehd.decoder", mapped["selectedDecoder"])
    assertEquals(true, mapped["passthroughEnabled"])
    assertEquals(false, mapped["downmixEnabled"])
    assertEquals(false, mapped["normalizationEnabled"])
    assertEquals("player", mapped["uiState"])
  }

  @Test
  fun reducesRemoteCodecMetadataToFixedContextValues() {
    assertEquals("audio:eac3", AndroidRuntimeDiagnostics.codecContextForMime("audio/eac3-joc"))
    assertEquals("video:dolby_vision", AndroidRuntimeDiagnostics.codecContextForMime("video/dolby-vision"))
    assertEquals("audio:other", AndroidRuntimeDiagnostics.codecContextForMime("audio/user-defined"))
    assertNull(AndroidRuntimeDiagnostics.codecContextForMime("https://example.test/private"))
    assertEquals("unknown", AndroidRuntimeDiagnostics.sanitizeDecoderName("decoder with a remote label"))
    assertNull(AndroidRuntimeDiagnostics.sanitizeUiState("server-name"))
  }

  // 1.6.39 — ANR evidence collection. The trace the system writes for an
  // ANR is capped before it is persisted, so a huge trace can never
  // grow the app's storage without bound.
  @Test
  fun persistsAnrTraceCappedAt128KiB() {
    val dir = Files.createTempDirectory("anr-trace-test").toFile()
    try {
      val big = ByteArray(1024 * 1024) { 'x'.code.toByte() }
      val file = AnrTraceStore.persistTrace(big.inputStream(), 100L, dir)
      assertNotNull(file)
      assertTrue(file!!.length() <= 128L * 1024)
      assertTrue(file.readText().startsWith("xxxx"))
    } finally {
      dir.deleteRecursively()
    }
  }

  @Test
  fun newerAnrTraceReplacesTheOldOne() {
    val dir = Files.createTempDirectory("anr-trace-test").toFile()
    try {
      val first = AnrTraceStore.persistTrace("trace-one".byteInputStream(), 100L, dir)
      assertNotNull(first)
      assertTrue(first!!.exists())
      val second = AnrTraceStore.persistTrace("trace-two".byteInputStream(), 101L, dir)
      assertNotNull(second)
      assertFalse(first.exists())
      assertEquals("trace-two", second!!.readText())
    } finally {
      dir.deleteRecursively()
    }
  }

  @Test
  fun persistsNothingForANullTraceStream() {
    val dir = Files.createTempDirectory("anr-trace-test").toFile()
    try {
      assertNull(AnrTraceStore.persistTrace(null, 100L, dir))
      assertEquals(0, dir.listFiles()?.size ?: 0)
    } finally {
      dir.deleteRecursively()
    }
  }

  @Test
  fun sanitizesProcessStateSummaryToFixedVocabularyBytes() {
    val sanitize = AnrTraceStore::sanitizeProcessStateSummary
    assertEquals("feed-parse:slide", sanitize("feed-parse:slide".toByteArray(Charsets.UTF_8)))
    assertNull(sanitize(null))
    assertNull(sanitize("   ".toByteArray(Charsets.UTF_8)))
    assertNull(sanitize("bad\u0000label".toByteArray(Charsets.UTF_8)))
    assertNull(sanitize("https://example.test/private".toByteArray(Charsets.UTF_8)))
    assertEquals(128, sanitize("a".repeat(200).toByteArray(Charsets.UTF_8))!!.length)
  }

  @Test
  fun persistsTraceUnderTheTimestampedName() {
    val dir = Files.createTempDirectory("anr-trace-test").toFile()
    try {
      val file = AnrTraceStore.persistTrace("trace-one".byteInputStream(), 100L, dir)
      assertNotNull(file)
      assertEquals("anr_trace_100.txt", file!!.name)
      assertEquals("trace-one", file.readText())
    } finally {
      dir.deleteRecursively()
    }
  }

  @Test
  fun sameExitReadTwiceYieldsTheTracePathOnce() {
    // Production attaches the trace path to the map only after takeIfNew
    // accepts the exit — and takeIfNew accepts a dedupe key once. So the
    // same exit read twice hands its trace path to the caller exactly
    // once, and the second read persists no new trace either.
    var storedKey: String? = null
    val store = PreviousExitReportStore(
      readDedupeKey = { storedKey },
      persistDedupeKey = { key ->
        storedKey = key
        true
      }
    )
    val report = mappedRecord(timestamp = 100)

    val first = store.takeIfNew(report)?.toMutableMap()?.also { it["tracePath"] = "/tmp/anr_trace_100.txt" }
    assertNotNull(first)
    assertEquals("/tmp/anr_trace_100.txt", first!!["tracePath"])
    assertNull(store.takeIfNew(report))
  }

  private fun mappedRecord(timestamp: Long, startupPhase: String? = null): PreviousExitReport = AndroidExitReportMapper.map(
    record = HistoricalExitRecord(
      reason = 4,
      status = 1,
      importance = 100,
      timestamp = timestamp
    ),
    deviceModel = "NVIDIA Shield",
    apiLevel = 35,
    abi = "arm64-v8a",
    lowRam = false,
    startupPhase = startupPhase
  )
}
