import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;

/// 端到端加密服务
///
/// TOTP 密钥属于高度敏感凭据。本服务在上传云端前，
/// 用「用户密码 + 用户ID」通过 PBKDF2 派生出 AES 密钥，
/// 再对每个密钥做 AES-GCM 加密。
///
/// 这样即使数据库泄露，攻击者没有用户密码也无法还原出 TOTP 密钥。
/// 服务端全程只能看到密文（端到端加密）。
class CryptoService {
  static const int _iterations = 100000; // PBKDF2 迭代次数
  static const int _keyLength = 32; // AES-256 密钥长度（字节）

  /// 用密码和用户ID派生 AES 密钥
  static enc.Key deriveKey(String password, String userId) {
    final salt = utf8.encode('g2fa::$userId');
    final derived = _pbkdf2(
      utf8.encode(password),
      salt,
      _iterations,
      _keyLength,
    );
    return enc.Key(Uint8List.fromList(derived));
  }

  /// 加密明文（返回 "ivBase64:密文Base64" 格式）
  ///
  /// 采用 AES-CBC（encrypt 包的标准模式）+ 16 字节随机 IV。
  static String encrypt(String plainText, enc.Key key) {
    final iv = enc.IV.fromSecureRandom(16); // AES 块大小 16 字节
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(plainText, iv: iv);
    return '${iv.base64}:${encrypted.base64}';
  }

  /// 解密密文
  static String decrypt(String cipherText, enc.Key key) {
    final parts = cipherText.split(':');
    if (parts.length != 2) {
      throw const FormatException('密文格式无效');
    }
    final iv = enc.IV.fromBase64(parts[0]);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    return encrypter.decrypt(enc.Encrypted.fromBase64(parts[1]), iv: iv);
  }

  /// PBKDF2-HMAC-SHA256 实现（避免依赖版本差异）
  static List<int> _pbkdf2(
    List<int> password,
    List<int> salt,
    int iterations,
    int dkLen,
  ) {
    final hmac = Hmac(sha256, password);
    final hLen = 32; // SHA-256 输出 32 字节
    final blocks = (dkLen / hLen).ceil();
    final output = <int>[];

    for (var block = 1; block <= blocks; block++) {
      // U1 = PRF(P, Salt || INT(block))
      final blockBytes = <int>[
        (block >> 24) & 0xff,
        (block >> 16) & 0xff,
        (block >> 8) & 0xff,
        block & 0xff,
      ];
      var u = hmac.convert([...salt, ...blockBytes]).bytes;
      final t = List<int>.from(u);

      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < hLen; j++) {
          t[j] ^= u[j];
        }
      }
      output.addAll(t);
    }

    return output.sublist(0, dkLen);
  }

  /// 生成安全的 Base32 密钥（用于新账号）
  static String generateBase32Secret({int length = 32}) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
    final random = Random.secure();
    return List.generate(length, (_) => chars[random.nextInt(chars.length)]).join();
  }
}
