import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'platform.dart';

/// Voice notes: record (AAC, small size for sending) and play back base64 audio.
class VoiceNotes {
  static final AudioRecorder _rec = AudioRecorder();
  static final AudioPlayer player = AudioPlayer();
  static final ValueNotifier<String?> playing = ValueNotifier<String?>(null);
  static bool _init = false;
  /// Windows' AAC encoder needs >= 96 kbps, so notes are kept a bit shorter there.
  static int get maxSeconds => Plat.isWindows ? 60 : 90;
  static final Map<int, int> _durCache = {};

  static void _ensure() {
    if (_init) return;
    _init = true;
    player.onPlayerComplete.listen((_) => playing.value = null);
  }

  static Future<bool> start() async {
    try {
      if (!await _rec.hasPermission()) return false;
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/shx_rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
      // Media Foundation (Windows) only accepts 44.1/48 kHz and 96..192 kbps for AAC-LC.
      final cfg = Plat.isWindows
          ? const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 96000, sampleRate: 44100, numChannels: 1)
          : const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 24000, sampleRate: 16000, numChannels: 1);
      await _rec.start(cfg, path: path);
      return true;
    } catch (e) {
      debugPrint('record error: $e');
      return false;
    }
  }

  /// Stops recording and returns the base64 audio (or null).
  static Future<String?> stop() async {
    try {
      final path = await _rec.stop();
      if (path == null) return null;
      final f = File(path);
      if (!await f.exists()) return null;
      final bytes = await f.readAsBytes();
      if (bytes.isEmpty) return null;
      return base64Encode(bytes);
    } catch (e) {
      debugPrint('stop error: $e');
      return null;
    }
  }

  static Future<void> cancel() async {
    try {
      await _rec.stop();
    } catch (_) {}
  }

  /// Plays base64 audio; [key] identifies the note (for the playing indicator / cache).
  static Future<void> play(String b64, String key) async {
    _ensure();
    try {
      if (playing.value == key) {
        await player.stop();
        playing.value = null;
        return;
      }
      final dir = await getTemporaryDirectory();
      final safe = key.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
      final f = File('${dir.path}/shx_vn_$safe.m4a');
      if (!await f.exists()) await f.writeAsBytes(base64Decode(b64), flush: true);
      await player.stop();
      playing.value = key;
      await player.play(DeviceFileSource(f.path));
    } catch (e) {
      debugPrint('play error: $e');
      playing.value = null;
    }
  }

  static Future<void> stopPlay() async {
    try {
      await player.stop();
    } catch (_) {}
    playing.value = null;
  }

  /// Duration (seconds) of a note: read from the MP4 'mvhd' header when possible
  /// (works for notes recorded on Android *and* Windows), otherwise estimated.
  static int approxSeconds(String b64) {
    final key = Object.hash(b64.length, b64.hashCode);
    final c = _durCache[key];
    if (c != null) return c;
    var secs = ((b64.length * 3 / 4) / 3000).round();
    try {
      final b = base64Decode(b64);
      for (var i = 0; i + 40 < b.length; i++) {
        if (b[i] == 0x6d && b[i + 1] == 0x76 && b[i + 2] == 0x68 && b[i + 3] == 0x64) {
          final v = b[i + 4];
          int u32(int o) => (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];
          int ts, dur;
          if (v == 1) {
            ts = u32(i + 8 + 16);
            dur = u32(i + 8 + 20) * 4294967296 + u32(i + 8 + 24);
          } else {
            ts = u32(i + 8 + 8);
            dur = u32(i + 8 + 12);
          }
          if (ts > 0 && dur > 0) secs = (dur / ts).round();
          break;
        }
      }
    } catch (_) {}
    final r = secs.clamp(1, 600);
    _durCache[key] = r;
    return r;
  }
}
