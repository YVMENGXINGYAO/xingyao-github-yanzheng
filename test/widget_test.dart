// 简单的冒烟测试：验证数据模型与 TOTP 算法
import 'package:flutter_test/flutter_test.dart';
import 'package:github_2fa_manager/models/github_account.dart';
import 'package:github_2fa_manager/utils/totp_service.dart';

void main() {
  test('GitHubAccount 序列化/反序列化', () {
    final account = GitHubAccount(
      id: 'test-id',
      username: 'octocat',
      secret: 'JBSWY3DPEHPK3PXP',
      createdAt: DateTime.parse('2026-01-01T00:00:00.000Z'),
    );
    final json = account.toJson();
    final restored = GitHubAccount.fromJson(json);
    expect(restored.username, 'octocat');
    expect(restored.secret, 'JBSWY3DPEHPK3PXP');
  });

  test('TOTP 生成 6 位数字', () {
    final code = TOTPService.generateTOTP('JBSWY3DPEHPK3PXP');
    expect(code.length, 6);
    expect(int.tryParse(code), isNotNull);
  });

  test('倒计时在 1-30 秒范围', () {
    final remaining = TOTPService.secondsRemaining();
    expect(remaining, greaterThanOrEqualTo(1));
    expect(remaining, lessThanOrEqualTo(30));
  });
}
