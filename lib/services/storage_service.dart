import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/github_account.dart';
import 'crypto_service.dart';

/// 纯本地存储服务
///
/// - TOTP 密钥保存在手机系统安全存储（Android Keystore / iOS Keychain），
///   不上传任何服务器，不需要登录，不需要网络。
/// - 换机迁移：用「导出备份 / 导入备份」生成一个用密码加密的文本，
///   自己复制到新手机即可。
/// - 兼容旧版本存在 SharedPreferences 的本地缓存。
class StorageService {
  static const String _secureKey = 'github_accounts_v3';
  static const String _legacyKey = 'github_accounts_cache';
  static const String _backupSaltUser = 'local-backup';

  static const FlutterSecureStorage _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static final _accountsController =
      StreamController<List<GitHubAccount>>.broadcast();
  static Stream<List<GitHubAccount>> get accountsStream =>
      _accountsController.stream;

  static List<GitHubAccount> _cache = [];

  /// 初始化：读取本地账号
  static Future<void> init() async {
    await refresh();
  }

  /// 刷新数据流
  static Future<void> refresh() async {
    _cache = await loadAccounts();
    if (!_accountsController.isClosed) {
      _accountsController.add(_cache);
    }
  }

  /// 加载账号列表（优先安全存储，兼容旧版缓存）
  static Future<List<GitHubAccount>> loadAccounts() async {
    try {
      final raw = await _secure.read(key: _secureKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        return list
            .map((e) => GitHubAccount.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    // 兼容旧版本存在 SharedPreferences 的明文缓存
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList(_legacyKey) ?? [];
      return jsonList
          .map((s) {
            try {
              return GitHubAccount.fromJson(jsonDecode(s));
            } catch (_) {
              return null;
            }
          })
          .whereType<GitHubAccount>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// 保存整个账号列表
  static Future<bool> saveAccounts(List<GitHubAccount> accounts) async {
    _cache = accounts;
    if (!_accountsController.isClosed) {
      _accountsController.add(accounts);
    }
    final json = jsonEncode(accounts.map((a) => a.toJson()).toList());
    try {
      await _secure.write(key: _secureKey, value: json);
      return true;
    } catch (_) {
      // 极端情况下安全存储不可用，回退到本地偏好
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(
          _legacyKey,
          accounts.map((a) => jsonEncode(a.toJson())).toList(),
        );
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  static Future<bool> addAccount(GitHubAccount account) async {
    final accounts = await loadAccounts();
    accounts.add(account);
    return saveAccounts(accounts);
  }

  static Future<bool> deleteAccount(String id) async {
    final accounts = await loadAccounts();
    accounts.removeWhere((acc) => acc.id == id);
    return saveAccounts(accounts);
  }

  static Future<bool> updateAccount(GitHubAccount account) async {
    final accounts = await loadAccounts();
    final index = accounts.indexWhere((acc) => acc.id == account.id);
    if (index != -1) {
      accounts[index] = account;
      return saveAccounts(accounts);
    }
    return false;
  }

  static Future<List<GitHubAccount>> getActiveAccounts() async {
    final accounts = await loadAccounts();
    return accounts.where((acc) => acc.isActive).toList();
  }

  /// 导出加密备份文本（用备份密码加密，可安全复制/发送给自己）
  static Future<String> exportBackup(String password) async {
    final accounts = await loadAccounts();
    final json = jsonEncode(accounts.map((a) => a.toJson()).toList());
    final key = CryptoService.deriveKey(password, _backupSaltUser);
    return CryptoService.encrypt(json, key);
  }

  /// 导入加密备份文本，返回导入的账号数
  /// 按 id 去重，同 id 以备份中的为准（合并而非清空）
  static Future<int> importBackup(String password, String text) async {
    final key = CryptoService.deriveKey(password, _backupSaltUser);
    final json = CryptoService.decrypt(text.trim(), key);
    final list = jsonDecode(json) as List<dynamic>;
    final imported = list
        .map((e) => GitHubAccount.fromJson(e as Map<String, dynamic>))
        .toList();

    final current = await loadAccounts();
    final merged = <String, GitHubAccount>{for (final a in current) a.id: a};
    for (final a in imported) {
      merged[a.id] = a;
    }
    await saveAccounts(merged.values.toList());
    return imported.length;
  }
}
