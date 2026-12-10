package com.plentv.app.miniplayer

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/// 1.6.60-test1 — no-op bridge for the libVLC and GSY mini-player engines.
///
/// Both players are driven entirely from Dart through their own
/// plugins (`vlc_player`'s method channels, `kinetic_player`'s
/// platform views); there is no native player object of ours to talk
/// to. But [PlayerBase] subscribes to an event channel in its
/// constructor and invokes a native `dispose` when it goes away, so
/// the channels must exist or the Dart side hits
/// MissingPluginException (and the event subscription's onError would
/// surface a PlayerError into the tune). This plugin registers both
/// channel pairs and answers nothing: `dispose` succeeds (there is
/// nothing to tear down) and every other method is notImplemented.
///
/// Same shape as the fvp bridge (`FvpPlayerBridgePlugin`); kept
/// separate so the ship build's fvp bridge stays untouched. It must
/// never gain real behaviour — if VLC or GSY ever needs a native
/// call, that is a new design, not an addition here.
class MiniPlayerBridgePlugin :
  FlutterPlugin,
  MethodChannel.MethodCallHandler,
  EventChannel.StreamHandler {

  companion object {
    private val CHANNELS = listOf(
      "com.plezy/vlc_player" to "com.plezy/vlc_player/events",
      "com.plezy/gsy_player" to "com.plezy/gsy_player/events",
    )
  }

  private val methodChannels = mutableListOf<MethodChannel>()
  private val eventChannels = mutableListOf<EventChannel>()

  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    for ((methodName, eventName) in CHANNELS) {
      methodChannels += MethodChannel(binding.binaryMessenger, methodName).also {
        it.setMethodCallHandler(this)
      }
      eventChannels += EventChannel(binding.binaryMessenger, eventName).also {
        it.setStreamHandler(this)
      }
    }
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    for (channel in methodChannels) channel.setMethodCallHandler(null)
    methodChannels.clear()
    for (channel in eventChannels) channel.setStreamHandler(null)
    eventChannels.clear()
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "dispose" -> result.success(null)
      else -> result.notImplemented()
    }
  }

  override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
    // No native events: VLC/GSY state arrives over their own
    // plugin channels / Dart ValueNotifiers, not here.
  }

  override fun onCancel(arguments: Any?) {
    // Nothing to tear down.
  }
}
