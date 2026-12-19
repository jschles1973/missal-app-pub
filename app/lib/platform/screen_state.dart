// Whether the phone's screen is on: leaving the app pauses the rosary, locking the screen does not (Jason
// 2026-12-19, Build 26). R23.9.
import 'package:flutter/services.dart';

const _channel = MethodChannel('missal/platform');

/// True while the screen is on (or off Android, where nothing reports it).
Future<bool> screenIsOn() async {
  try {
    return await _channel.invokeMethod<bool>('screenOn') ?? true;
  } on MissingPluginException {
    return true;
  } on PlatformException {
    return true;
  }
}
