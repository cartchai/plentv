package com.plentv.app

import android.content.Context
import java.io.File
import org.junit.After
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/**
 * 1.6.45 — the JVM uncaught-exception handler closes the API-28
 * blindness: a Kotlin/Java crash must leave a record the next dump
 * can name.
 *
 * Failing-first: JvmCrashHandler does not exist on base `c4e33bc56`,
 * so this file fails to compile there.
 */
@RunWith(RobolectricTestRunner::class)
class JvmCrashHandlerTest {

  private lateinit var context: Context
  private lateinit var filesDir: File
  private var previousHandler: Thread.UncaughtExceptionHandler? = null

  @Before
  fun setUp() {
    context = RuntimeEnvironment.getApplication()
    filesDir = context.filesDir
    previousHandler = Thread.getDefaultUncaughtExceptionHandler()
    JvmCrashHandler.resetForTesting()
    File(filesDir, JvmCrashHandler.FILE_NAME).delete()
  }

  @After
  fun tearDown() {
    Thread.setDefaultUncaughtExceptionHandler(previousHandler)
    JvmCrashHandler.resetForTesting()
    File(filesDir, JvmCrashHandler.FILE_NAME).delete()
  }

  @Test
  fun buildCrashTextNamesThreadTypeAndStack() {
    val thread = Thread("test-thread")
    val error = RuntimeException("boom ?password=hunter2")
    val text = JvmCrashHandler.buildCrashText(thread, error)
    assertTrue(text.contains("Thread: test-thread"))
    assertTrue(text.contains("Error: java.lang.RuntimeException"))
    assertTrue(text.contains("Message: boom"))
    assertFalse(text.contains("hunter2"))
    assertTrue(text.contains("password=[REDACTED]"))
    assertTrue(text.contains("JvmCrashHandlerTest"))
  }

  @Test
  fun writeCrashFileWritesTypeAndStack() {
    val error = IllegalStateException("kaboom")
    JvmCrashHandler.writeCrashFile(context, Thread.currentThread(), error)
    val file = File(filesDir, JvmCrashHandler.FILE_NAME)
    assertTrue(file.exists())
    val text = file.readText()
    assertTrue(text.contains("Error: java.lang.IllegalStateException"))
    assertTrue(text.contains("Message: kaboom"))
    assertTrue(text.contains("JvmCrashHandlerTest"))
  }

  @Test
  fun installChainsToPreviousHandlerAndRecords() {
    var previousCalled = false
    Thread.setDefaultUncaughtExceptionHandler { _, _ -> previousCalled = true }
    JvmCrashHandler.install(context)
    val handler = Thread.getDefaultUncaughtExceptionHandler()
    assertNotNull(handler)
    val error = RuntimeException("chained boom")
    handler!!.uncaughtException(Thread.currentThread(), error)
    assertTrue(previousCalled)
    val text = File(filesDir, JvmCrashHandler.FILE_NAME).readText()
    assertTrue(text.contains("Error: java.lang.RuntimeException"))
    assertTrue(text.contains("chained boom"))
  }
}
