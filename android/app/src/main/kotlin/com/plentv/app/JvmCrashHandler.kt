package com.plentv.app

import android.content.Context
import android.os.Process
import android.util.Log
import java.io.File
import java.io.FileWriter
import java.io.PrintWriter
import java.io.StringWriter
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * JVM uncaught-exception handler (1.6.45, Fire Stick boot crash).
 *
 * On API 28 the app cannot see previous exits or ANR traces, so a
 * Kotlin/Java exception on any thread leaves no record at all — the
 * next launch's dump just says "Last crash: none recorded". This
 * handler writes the exception (thread, type, message, stack) to
 * `jvm_crash.txt` in the app support directory — the same directory
 * Dart's `getApplicationSupportDirectory()` resolves to
 * (`context.filesDir`), so the Dart side reads it into the
 * emergency-saver dump and the Logs-screen submit.
 *
 * The write is synchronous with a flush, then the previous default
 * handler runs so the system still kills/reports the process exactly
 * as it would have. Installed once from [PlezyActivity.onCreate],
 * first thing, so even an early crash is recorded. Never throws: a
 * handler that throws is worse than no handler.
 *
 * The file content is lightly redacted at write time (credential-like
 * query params); the Dart side redacts again on read, and the dump
 * redacts the whole text before export.
 */
object JvmCrashHandler {
  const val FILE_NAME = "jvm_crash.txt"

  private const val TAG = "JvmCrashHandler"

  /** Stack lines kept — a deep native-driven trace is cut, not kept whole. */
  private const val MAX_STACK_LINES = 200

  /** File bytes kept — the dump must stay small on a low-end device. */
  private const val MAX_FILE_BYTES = 32 * 1024

  private val credentialParamPattern =
    Regex("((?i)(password|passwd|username|user|token|api[_-]?key|auth|secret)=)[^&\\s]*")

  @Volatile
  private var installed = false

  /** Installs the handler once. Safe to call repeatedly; later calls are no-ops. */
  fun install(context: Context) {
    if (installed) return
    installed = true
    val appContext = context.applicationContext
    val previous = Thread.getDefaultUncaughtExceptionHandler()
    Thread.setDefaultUncaughtExceptionHandler { thread, throwable ->
      try {
        writeCrashFile(appContext, thread, throwable)
      } catch (_: Throwable) {
        // The record must never break the crash path.
      }
      if (previous != null) {
        previous.uncaughtException(thread, throwable)
      } else {
        try {
          Log.e(TAG, "Uncaught exception on ${thread.name}", throwable)
        } catch (_: Throwable) {
          // Logging must never break the crash path either.
        }
        Process.killProcess(Process.myPid())
      }
    }
  }

  /** Writes one crash record, synchronously with a flush. Never throws. */
  fun writeCrashFile(context: Context, thread: Thread, throwable: Throwable) {
    try {
      val file = File(context.filesDir, FILE_NAME)
      file.parentFile?.mkdirs()
      val text = buildCrashText(thread, throwable)
      FileWriter(file, false).use { writer ->
        writer.write(text.take(MAX_FILE_BYTES))
        writer.flush()
      }
    } catch (_: Throwable) {
      // Best effort: a diagnostics write must never throw.
    }
  }

  /** The record text, for the test to assert on without touching disk. */
  fun buildCrashText(thread: Thread, throwable: Throwable): String {
    val stamp = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
      timeZone = TimeZone.getTimeZone("UTC")
    }.format(Date())
    val writer = StringWriter()
    throwable.printStackTrace(PrintWriter(writer))
    val stack = writer.toString().lineSequence().take(MAX_STACK_LINES).joinToString("\n")
    val raw =
      "JVM crash\n" +
        "When: $stamp\n" +
        "Thread: ${thread.name}\n" +
        "Error: ${throwable.javaClass.name}\n" +
        "Message: ${throwable.message ?: ""}\n" +
        "Stack trace:\n" +
        stack
    return redact(raw).trimEnd() + "\n"
  }

  /** Test seam: resets the installed flag so a test can install again. */
  fun resetForTesting() {
    installed = false
  }

  private fun redact(text: String): String =
    credentialParamPattern.replace(text, "$1[REDACTED]")
}
