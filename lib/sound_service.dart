import 'package:audioplayers/audioplayers.dart';

/// Phát âm thanh cảnh báo và âm thanh kết thúc.
///
/// Muốn đổi âm thanh: thay file trong assets/sounds/ (giữ nguyên tên file).
class SoundService {
  static const warningAsset = 'sounds/warning.wav';
  static const endAsset = 'sounds/end.wav';

  final AudioPlayer _warningPlayer = AudioPlayer(playerId: 'warning');
  final AudioPlayer _endPlayer = AudioPlayer(playerId: 'end');

  Future<void> init() async {
    // Phát cả khi iPhone gạt chế độ im lặng, và không tắt nhạc của app khác.
    final context = AudioContextConfig(
      focus: AudioContextConfigFocus.mixWithOthers,
      respectSilence: false,
    ).build();
    await AudioPlayer.global.setAudioContext(context);
    for (final p in [_warningPlayer, _endPlayer]) {
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setVolume(1.0);
    }
    await _warningPlayer.setSource(AssetSource(warningAsset));
    await _endPlayer.setSource(AssetSource(endAsset));
  }

  Future<void> playWarning() => _replay(_warningPlayer, warningAsset);

  Future<void> playEnd() => _replay(_endPlayer, endAsset);

  Future<void> stopAll() async {
    await _warningPlayer.stop();
    await _endPlayer.stop();
  }

  Future<void> _replay(AudioPlayer player, String asset) async {
    try {
      await player.stop();
      await player.play(AssetSource(asset), volume: 1.0);
    } catch (_) {
      // Bỏ qua lỗi phát âm thanh để không làm gián đoạn đồng hồ.
    }
  }

  Future<void> dispose() async {
    await _warningPlayer.dispose();
    await _endPlayer.dispose();
  }
}
