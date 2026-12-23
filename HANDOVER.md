# 星瑤GitHub验证 — 项目交接文档

> 版本：v1.0（本地离线版） · 更新日期：2026-12-23
> 用途：把项目交给下一位维护者时，快速了解背景、产物、构建方式与遗留事项。

---

## 1. 一句话概况

「星瑤GitHub验证」是一个基于 Flutter 开发的 **Android 本地离线 GitHub 双重验证（TOTP）工具**。
安装即用，不需要网络、账号登录、服务器或 VPN；2FA 密钥只存在手机系统安全存储里。

| 项目 | 内容 |
|---|---|
| GitHub 仓库 | https://github.com/YVMENGXINGYAO/xingyao-github-yanzheng |
| 默认分支 | `main`（公开仓库，MIT License） |
| Release | https://github.com/YVMENGXINGYAO/xingyao-github-yanzheng/releases/tag/v1.0 |
| APK 下载地址 | https://github.com/YVMENGXINGYAO/xingyao-github-yanzheng/releases/download/v1.0/xingyao-github-yanzheng.apk |
| 本地 APK | `星瑤GitHub验证.apk`（约 54 MB） |
| 应用显示名 | `星瑤GitHub验证`（`AndroidManifest.xml` 中 `android:label`） |
| 应用图标 | 由用户提供的图片去除「AI生成」水印后生成，已放入各 `mipmap-*` 密度目录 |

---

## 2. 决策背景（为什么最终是离线版）

项目经历过三个阶段：

1. **本地 TOTP 版**：账号与密钥存本地，可生成标准验证码。
2. **Supabase 云同步版**：为支持「账号密码登录 + 多设备同步」接入了 Supabase Auth、PostgreSQL、RLS、Realtime 与 AES 端到端加密。
3. **回退纯离线版（当前）**：Supabase 服务器在境外，国内访问需要**一直挂 VPN**；用户明确不接受，且 TOTP 计算本身完全不需要联网。因此删除全部云端代码，回归纯本地方案。

结论：**不要再把云同步加回来**，除非有境内可长期稳定访问、且用户愿意维护的自有服务器。换机迁移通过「加密备份文本」解决即可。

---

## 3. 功能与关键实现

| 能力 | 实现位置 | 说明 |
|---|---|---|
| TOTP 验证码 | `lib/utils/totp_service.dart` | RFC 6238 / HMAC-SHA1，Base32 解码，30 秒周期，自动刷新与倒计时 |
| 密钥安全存储 | `lib/services/storage_service.dart` | `flutter_secure_storage` + `AndroidOptions(encryptedSharedPreferences: true)`，底层 Android Keystore；主键 `github_accounts_v3` |
| 旧版兼容 | 同上 | 安全存储为空时回退读取 `SharedPreferences` 的 `github_accounts_cache`；写入失败时也会回退到该键 |
| 加密备份 / 导入 | `lib/services/crypto_service.dart`、`storage_service.dart` | 备份密码 + 固定 salt `local-backup` 经 PBKDF2-HMAC-SHA256（100000 次迭代）派生 AES-256 密钥，AES-CBC + 16 字节随机 IV；密文格式 `ivBase64:cipherBase64`；导入按账号 `id` 合并去重，不清空现有数据 |
| 应用入口 | `lib/main.dart` | 无登录门禁，直接进 `HomeScreen`；`MaterialApp.title` 为「星瑤GitHub验证」 |
| 界面 | `lib/screens/` | `home_screen.dart`（验证码列表）、`add_account_screen.dart`（添加账号）、`settings_screen.dart`（导出/导入备份、关于） |

**换机迁移流程**：旧机「设置 → 导出备份 → 设密码 → 复制加密文本」；新机「设置 → 导入备份 → 同一密码 → 粘贴文本」。密码遗忘不可恢复，应同时保留 GitHub 备用码。

---

## 4. 构建环境与复现步骤

本机使用独立工具链目录 `.toolchain/`（已加入 `.gitignore`，不进 git 仓库）：

| 组件 | 版本 / 路径 |
|---|---|
| Flutter | 3.50.3（`.toolchain/flutter`） |
| Dart | 3.14.3 |
| JDK | Huawei OpenJDK 17.0.2（`.toolchain/jdk-17.0.2`），避免使用 Java 25 |
| Android SDK | Platform 35 / build-tools 35 / platform-tools 36（`.toolchain/android-sdk`） |
| Gradle | 9.5.0（wrapper 已手动缓存 `gradle-9.5.0-all.zip`） |
| 国内镜像 | `pub.flutter-io.cn`、`storage.flutter-io.cn`，Gradle 配置阿里云镜像 |

复现构建：

```bash
source .toolchain/env.sh
flutter pub get
flutter build apk --release
# 产物：build/app/outputs/flutter-apk/app-release.apk
# 交付时把它复制并改名为「星瑤GitHub验证.apk」
```

图标资源：`.toolchain/resize_icon.py`（纯 Python 标准库 PNG 缩放），从去水印后的
`processed_image_1439661065-ProcessImageAsync-5484a5630897cb2f56376966f68816dbt_1.png`
生成 48/72/96/144/192 五种密度的 `ic_launcher.png`。

---

## 5. 仓库与发布流程（重要）

- 源码通过 **GitHub REST API** 上传（blob → tree → commit → 更新 `refs/heads/main`），参见 `.toolchain/push_via_api.py` 和 `.toolchain/finish_release.py`（需环境变量 `GITHUB_TOKEN`）。
- 原因：本机命令行 `git push` 走 `github.com:443`  CONNECT 常报 502，而 `api.github.com` / `uploads.github.com` 可正常访问。网页端也正常。
- **APK 大于 GitHub Blob API 限制（约 50 MB），不能进 git 历史**，只能作为 Release 附件发布到 `v1.0`。
- `.gitignore` 排除了 `.toolchain/`、`build/`、`.workbuddy/`、旧 APK 与临时产物；即仓库里只有 36 个源码/文档文件。
- README 顶部已放 APK 下载链接。

---

## 6. 已知遗留与注意事项

1. **签名**：当前 APK 使用 Flutter debug 签名，可直接安装使用，但**不能上架 Google Play**，也不能作为同一签名体系的正式更新。如要长期分发，需生成正式 keystore 并配置 `android/app/build.gradle` 的 `signingConfigs`，妥善保管 keystore 与密码。
2. **文档过时**：
   - `SETUP_GUIDE.md` 是初版文档，其中「SharedPreferences 本地 JSON 存储」「检查网络加载头像」「中英文界面」等描述与当前离线版不符；以 `README.md` 和本文件为准。
   - `SUPABASE_SETUP.md` 是已废弃的云同步配置说明，**未纳入 git 仓库**，仅留在本地作历史记录。
3. **代码注释残留**：`lib/services/crypto_service.dart` 顶部注释仍写着「上传云端前 / 用用户密码+用户ID / 端到端加密」，属于云同步时代遗留；实际备份使用固定 salt `'local-backup'` 且完全本地，不影响功能，后续可清理。
4. **加密突破**：AES-CBC 未做消息认证（无 MAC/GCM tag），密文被篡改时会解密出乱码或异常；备份文本建议只通过可信渠道复制给自己。
5. **隐私提醒**：TOTP 密钥一旦泄露等同于 2FA 失效，任何导出文本、截图、备份密码都要按敏感凭据处理。

---

## 7. 交接检查清单

- [ ] 确认 APK 可从 Release 链接下载并能正常安装、显示「星瑤GitHub验证」
- [ ] 添加测试账号，验证验证码与 GitHub 官方 Authenticator 一致
- [ ] 验证「导出备份 → 卸载/清空 → 导入备份」完整恢复流程
- [ ] 如需正式发布：生成正式签名 keystore，重新打包并新建 Release
- [ ] 如需继续改代码：按第 4 节配置工具链，`flutter analyze` + `flutter test` 后构建
