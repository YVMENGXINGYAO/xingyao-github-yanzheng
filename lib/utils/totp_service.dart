import 'dart:math';
import 'package:crypto/crypto.dart';

/// TOTP 生成器服务（RFC 6238 标准实现：HMAC-SHA1 / 30秒 / 6位）
class TOTPService {
  static const int timeStep = 30; // 30 秒一个时间步
  static const int codeDigits = 6; // 6 位验证码
  static const String _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  /// 从 Base32 密钥生成当前 TOTP 验证码
  static String generateTOTP(String secret) {
    final counter = DateTime.now().millisecondsSinceEpoch ~/ 1000 ~/ timeStep;
    final key = _base32Decode(secret);
    final counterBytes = _intToBytes(counter, 8);
    final hmac = Hmac(sha1, key).convert(counterBytes).bytes;

    // 动态截取：取最后一个字节的低 4 位作为偏移量
    final offset = hmac[hmac.length - 1] & 0x0f;
    final binary = ((hmac[offset] & 0x7f) << 24) |
        ((hmac[offset + 1] & 0xff) << 16) |
        ((hmac[offset + 2] & 0xff) << 8) |
        (hmac[offset + 3] & 0xff);

    final code = binary % _pow10(codeDigits);
    return code.toString().padLeft(codeDigits, '0');
  }

  /// 当前周期剩余秒数（用于倒计时显示）
  static int secondsRemaining() {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return timeStep - (now % timeStep);
  }

  /// 生成一个随机的 Base32 密钥（32 位）
  static String generateSecret({int length = 32}) {
    final random = Random.secure();
    return List.generate(
      length,
      (_) => _alphabet[random.nextInt(_alphabet.length)],
    ).join();
  }

  /// Base32 解码
  static List<int> _base32Decode(String input) {
    final cleaned = input.toUpperCase().replaceAll('=', '').replaceAll(' ', '');
    final result = <int>[];
    int buffer = 0;
    int bitsLeft = 0;

    for (int i = 0; i < cleaned.length; i++) {
      final index = _alphabet.indexOf(cleaned[i]);
      if (index < 0) {
        throw ArgumentError('无效的 Base32 字符: ${cleaned[i]}');
      }
      buffer = (buffer << 5) | index;
      bitsLeft += 5;
      if (bitsLeft >= 8) {
        bitsLeft -= 8;
        result.add((buffer >> bitsLeft) & 0xff);
      }
    }
    return result;
  }

  /// 验证验证码（允许前后一个时间窗口的偏差）
  static bool verifyTOTP(String secret, String code, {int window = 1}) {
    for (var i = -window; i <= window; i++) {
      if (_generateAtTime(secret, DateTime.now().add(Duration(seconds: i * timeStep))) == code) {
        return true;
      }
    }
    return false;
  }

  static String _generateAtTime(String secret, DateTime time) {
    final counter = time.millisecondsSinceEpoch ~/ 1000 ~/ timeStep;
    final key = _base32Decode(secret);
    final hmac = Hmac(sha1, key).convert(_intToBytes(counter, 8)).bytes;
    final offset = hmac[hmac.length - 1] & 0x0f;
    final binary = ((hmac[offset] & 0x7f) << 24) |
        ((hmac[offset + 1] & 0xff) << 16) |
        ((hmac[offset + 2] & 0xff) << 8) |
        (hmac[offset + 3] & 0xff);
    return (binary % _pow10(codeDigits)).toString().padLeft(codeDigits, '0');
  }

  static List<int> _intToBytes(int value, int length) {
    final bytes = List<int>.filled(length, 0);
    for (int i = 0; i < length; i++) {
      bytes[length - 1 - i] = (value >> (i * 8)) & 0xff;
    }
    return bytes;
  }

  static int _pow10(int n) {
    int result = 1;
    for (int i = 0; i < n; i++) {
      result *= 10;
    }
    return result;
  }
}
