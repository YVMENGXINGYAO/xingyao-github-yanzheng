# 星瑤GitHub验证（离线版）

> 📱 可直接下载安装：[星瑤GitHub验证 v1.0 APK](https://github.com/YVMENGXINGYAO/xingyao-github-yanzheng/releases/download/v1.0/xingyao-github-yanzheng.apk)

一个纯本地运行的 GitHub 双重验证（2FA）管理工具，使用 Flutter 开发。
**不需要网络、不需要注册账号、不上传任何数据**——装上就能用。

## 功能特性

- ✅ 纯离线运行：验证码生成完全在本机完成，不联网、不用 VPN
- ✅ 管理多个 GitHub 账号的 2FA 验证码
- ✅ 标准 TOTP 算法（RFC 6238，30 秒自动刷新）
- ✅ 一键复制验证码、倒计时进度条
- ✅ 密钥保存在手机系统安全存储（Android Keystore / iOS Keychain）
- ✅ 加密备份：导出/导入加密文本，换手机时迁移数据
- ✅ 应用名为「星瑤GitHub验证」，图标为定制图

## 为什么改回离线版

早期版本接入了 Supabase 云后端以支持账号登录和多设备同步，但 Supabase 服务器在境外，
国内网络需要一直挂 VPN 才能访问，实际使用很不方便。因此改回纯本地方案：
验证码生成本来就不需要联网（基于密钥 + 时间计算），云同步带来的麻烦远大于收益。

需要换手机时，用「设置 → 导出备份 / 导入备份」迁移即可（备份文本用你设置的密码加密）。

## 技术栈

| 用途 | 技术 |
|---|---|
| 跨平台 UI | Flutter |
| 密钥安全存储 | flutter_secure_storage（系统 Keystore/Keychain） |
| 备份加密 | AES-256-CBC（encrypt） |
| 密码派生 | PBKDF2-HMAC-SHA256（crypto） |
| 本地兼容缓存 | shared_preferences |

## 使用说明

1. 安装 `星瑤GitHub验证.apk`，打开即可使用（无需登录、无需网络）
2. 点右下角「添加账号」，输入 GitHub 用户名和 2FA 密钥（Base32）
3. 列表显示每个账号当前验证码，每 30 秒自动刷新，点复制图标可复制

**获取 GitHub 2FA 密钥**：GitHub → Settings → Security → Two-factor authentication → Authenticator app → 复制 setup key（Base32）。

**换手机迁移**：
- 旧手机：设置 → 导出备份 → 设一个备份密码 → 复制加密文本
- 新手机：设置 → 导入备份 → 输入同一密码 → 粘贴文本 → 导入

> ⚠️ 请牢记备份密码，遗忘后无法解密备份。建议同时保留 GitHub 的备用码。

## 构建（开发者）

```bash
# 项目自带国内镜像工具链（.toolchain/）
source .toolchain/env.sh
flutter pub get
flutter build apk --release
```

产物：`build/app/outputs/flutter-apk/app-release.apk`

## 项目结构

```
lib/
├── main.dart                    # 入口（纯本地，直接进主页）
├── models/github_account.dart   # 数据模型
├── services/
│   ├── crypto_service.dart      # 备份加解密 + 密钥派生
│   └── storage_service.dart     # 本地安全存储 + 备份导入导出
├── screens/
│   ├── home_screen.dart         # 主页（验证码列表）
│   ├── add_account_screen.dart  # 添加账号
│   └── settings_screen.dart     # 设置（删除/备份/关于）
└── utils/totp_service.dart      # TOTP 算法
```

## 许可证

MIT License
