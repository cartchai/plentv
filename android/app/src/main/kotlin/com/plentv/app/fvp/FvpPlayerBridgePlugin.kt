package com.plentv.app.fvp

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/// 1.6.60 F4 — no-op bridge for the fvp mini-player engine.
///
/// The MDK player is driven entirely from Dart over FFI
/// (`package:fvp/mdk.dart`); there is no native player object to talk
/// to. But [PlayerBase] subscribes to an event channel in its
/// constructor and invokes a native `dispose` when it goes away, so the
/// channels must exist or the Dart side hits MissingPluginException.
/// This plugin registers both channels and answers nothing: `dispose`
/// succeeds (there is nothing to tear down) and every other method is
/// notImplemented. It must never gain real behaviour — if fvp ever
/// needs a native call, that is a new design, not an addition here.
class FvpPlayerBridgePlugin :
  FlutterPlugin,
  MethodChannel.MethodCallHandler,
  EventChannel.StreamHandler {

  companion object {
    private const val METHOD_CHANNEL = "com.plezy/fvp_player"
    private const val EVENT_CHANNEL = "com.plezy/fvp_player/events"
  }

  private var methodChannel: MethodChannel? = null
  private var eventChannel: EventChannel? = null

  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    methodChannel = MethodChannel(binding.binaryMessenger, METHOD_CHANNEL).also {
      it.setMethodCallHandler(this)
    }
    eventChannel = EventChannel(binding.binaryMessenger, EVENT_CHANNEL).also {
      it.setStreamHandler(this)
    }
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    methodChannel?.setMethodCallHandler(null)
    methodChannel = null
    eventChannel?.setStreamHandler(null)
    eventChannel = null
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "dispose" -> result.success(null)
      else -> result.notImplemented()
    }
  }

  override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
    // No native events: the MDK callbacks arrive over FFI, not here.
  }

  override fun onCancel(arguments: Any?) {
    // Nothing to tear down.
  }
}
