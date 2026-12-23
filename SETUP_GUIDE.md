# GitHub 2FA Manager - 安装和构建指南

## 前置要求

### 1. 安装 Flutter SDK

**Windows 系统：**

1. 下载 Flutter SDK：https://docs.flutter.dev/get-started/install/windows
2. 解压到某个目录（建议路径不要包含中文或空格）
3. 例如：`C:\src\flutter`

**配置环境变量：**

1. 右键"此电脑" → "属性" → "高级系统设置" → "环境变量"
2. 在"系统变量"中找到 `Path`，点击"编辑"
3. 添加 Flutter 的 `bin` 目录路径
4. 例如：`C:\src\flutter\bin`
5. 保存并关闭所有窗口

**验证安装：**

打开新的命令行窗口，运行：

```bash
flutter --version
```

如果显示版本号，说明安装成功。

### 2. 安装 Android Studio（可选但推荐）

1. 下载 Android Studio：https://developer.android.com/studio
2. 安装时选择 "Android SDK"
3. 安装完成后，在 Android Studio 中：
   - 打开 `Tools` → `SDK Manager`
   - 在 `SDK Platforms` 选项卡中安装 Android 10.0 (API 29) 或更高版本
   - 在 `SDK Tools` 选项卡中安装：
     - Android SDK Build-Tools
     - Android Emulator
     - Android SDK Platform-Tools

### 3. 配置 Android 开发环境

1. 运行 `flutter doctor`
2. 检查输出，确保所有项目都显示 "✓" 或 "X"（需要额外配置的项）
3. 如果有红叉，按照提示安装缺少的组件

### 4. 安装依赖

在项目目录下运行：

```bash
flutter pub get
```

## 构建 APK

### 方式一：运行到设备

1. 连接 Android 手机（开启 USB 调试）
2. 运行：

```bash
flutter run
```

### 方式二：构建 APK

#### Debug APK（开发调试用）

```bash
flutter build apk --debug
```

输出文件：`build/app/outputs/flutter-apk/app-debug.apk`

#### Release APK（发布用）

```bash
flutter build apk --release
```

输出文件：`build/app/outputs/flutter-apk/app-release.apk`

#### 构建 App Bundle（推荐用于 Google Play）

```bash
flutter build appbundle --release
```

输出文件：`build/app/outputs/bundle/release/app-release.aab`

## 使用 APK

### 安装到手机

1. 将生成的 APK 文件传输到手机
2. 在手机上打开文件管理器，找到 APK 文件
3. 点击安装（可能需要允许"未知来源"应用安装）
4. 如果提示安全警告，点击"继续"

### 首次使用

1. 打开应用，点击"添加账号"
2. 输入 GitHub 用户名
3. 输入或生成验证码密钥（Base32 格式）
4. 确认密钥并保存
5. 应用会自动显示当前验证码

## 验证码密钥获取方法

1. 登录 GitHub
2. 访问：https://github.com/settings/security
3. 在 "Two-factor authentication" 部分
4. 点击 "Authenticator app"
5. 点击 "Change"
6. 选择 "Enter a setup key"
7. 复制显示的密钥（Base32 编码，16 或 32 位）
8. 在应用中粘贴密钥

## 常见问题

### Q: flutter 命令找不到？

A: 确保已正确配置环境变量，重启命令行窗口。

### Q: 构建失败？

A: 运行 `flutter doctor` 检查环境配置，确保所有组件都已安装。

### Q: APK 安装失败？

A: 检查 Android 版本是否过低，建议 Android 8.0 (API 26) 或更高。

### Q: 应用无法获取验证码？

A: 确认密钥正确，检查网络连接（如果需要加载头像）。

## 项目结构

```
github_2fa_manager/
├── lib/
│   ├── main.dart                 # 应用入口
│   ├── models/
│   │   └── github_account.dart   # GitHub 账号数据模型
│   ├── services/
│   │   └── storage_service.dart  # 本地存储服务
│   ├── screens/
│   │   ├── home_screen.dart      # 主界面
│   │   ├── add_account_screen.dart # 添加账号界面
│   │   └── settings_screen.dart  # 设置界面
│   ├── utils/
│   │   └── totp_service.dart     # TOTP 生成服务
│   └── widgets/                  # 自定义组件
├── assets/                        # 资源文件
├── pubspec.yaml                   # 依赖配置
├── README.md                      # 项目说明
└── SETUP_GUIDE.md                 # 本文件
```

## 技术细节

- **TOTP 算法**：使用 HMAC-SHA1 实现
- **存储方式**：SharedPreferences（本地 JSON 存储）
- **UI 框架**：Material Design 3
- **字体**：Google Fonts (Inter)
- **多语言**：支持中文和英文

## 支持

如有问题，请查看：
- Flutter 官方文档：https://docs.flutter.dev
- GitHub Issues：[项目地址]

## 更新日志

### v1.0.0 (2026-12-20)
- ✨ 初始版本
- ✅ 支持 TOTP 验证码生成
- ✅ 多账号管理
- ✅ 本地存储
- ✅ 中英文界面
