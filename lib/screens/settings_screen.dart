import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/github_account.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<GitHubAccount> _accounts = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    setState(() => _isLoading = true);
    _accounts = await StorageService.getActiveAccounts();
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _deleteAccount(String id, String username) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除账号 $username 吗？此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await StorageService.deleteAccount(id);
      await _loadAccounts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('账号已删除')),
        );
      }
    }
  }

  Future<void> _openGitHubSettings() async {
    const url = 'https://github.com/settings/security';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  /// 导出加密备份：输入密码 → 生成加密文本 → 可复制
  Future<void> _exportBackup() async {
    final passwordController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导出备份'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '设置一个备份密码，用于加密导出的密钥。请牢记此密码，导入时需要它。',
              style: TextStyle(fontSize: 13, height: 1.6),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: '备份密码',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('生成备份'),
          ),
        ],
      ),
    );

    if (result != true || passwordController.text.isEmpty) {
      passwordController.dispose();
      return;
    }
    final password = passwordController.text;
    passwordController.dispose();

    try {
      final text = await StorageService.exportBackup(password);
      if (!mounted) return;
      final backupController = TextEditingController(text: text);
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('备份已生成'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '复制下面整段文本，保存到自己的笔记或发给自己。换手机时粘贴导入即可。',
                style: TextStyle(fontSize: 13, height: 1.6),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 140,
                child: TextField(
                  controller: backupController,
                  maxLines: null,
                  expands: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: '加密备份文本',
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('关闭'),
            ),
            TextButton.icon(
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('复制'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('备份文本已复制')),
                );
              },
            ),
          ],
        ),
      );
      backupController.dispose();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$e')),
        );
      }
    }
  }

  /// 导入加密备份：粘贴文本 + 密码
  Future<void> _importBackup() async {
    final passwordController = TextEditingController();
    final textController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导入备份'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: '备份密码',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: '粘贴加密备份文本',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('导入'),
          ),
        ],
      ),
    );

    if (result != true) {
      passwordController.dispose();
      textController.dispose();
      return;
    }
    final password = passwordController.text;
    final text = textController.text;
    passwordController.dispose();
    textController.dispose();

    if (password.isEmpty || text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('密码和备份文本都不能为空')),
        );
      }
      return;
    }

    try {
      final count = await StorageService.importBackup(password, text);
      await _loadAccounts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('成功导入 $count 个账号')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导入失败：密码错误或备份文本损坏')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '设置',
          style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildSettingsContent(),
    );
  }

  Widget _buildSettingsContent() {
    return ListView(
      children: [
        if (_accounts.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('暂无活跃账号', style: TextStyle(fontSize: 16, color: Colors.grey)),
          )
        else
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '活跃账号 (${_accounts.length})',
              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[600]),
            ),
          ),
        ..._accounts.map((account) => _buildAccountTile(account)),
        const Divider(height: 1),

        // 备份迁移
        ListTile(
          leading: const Icon(Icons.backup),
          title: const Text('导出备份'),
          subtitle: const Text('加密后生成文本，换手机时用'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _exportBackup,
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: const Text('导入备份'),
          subtitle: const Text('粘贴备份文本恢复账号'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _importBackup,
        ),

        const Divider(height: 1),

        ListTile(
          leading: const Icon(Icons.code),
          title: const Text('GitHub 安全设置'),
          subtitle: const Text('管理你的两步验证设置'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _openGitHubSettings,
        ),

        const Divider(height: 1),

        const ListTile(
          leading: Icon(Icons.phone_android_outlined, color: Colors.indigo),
          title: Text('离线模式'),
          subtitle: Text('数据只保存在本机，不联网、不上传'),
        ),

        const Divider(height: 1),

        ListTile(
          leading: const Icon(Icons.info),
          title: const Text('关于'),
          subtitle: const Text('星瑤GitHub验证 v3.0.0（离线版）'),
          onTap: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('关于'),
                content: const Text(
                  '星瑤GitHub验证 v3.0.0（离线版）\n\n'
                  '纯本地运行，不需要网络、不用注册账号。\n\n'
                  '验证码密钥保存在手机系统安全区，不会上传到任何服务器。\n\n'
                  '换手机时请用「设置 → 导出备份 / 导入备份」迁移数据。'
                  '请牢记备份密码，遗忘后无法恢复备份。',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('关闭'),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAccountTile(GitHubAccount account) {
    return ListTile(
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: Colors.grey[200],
        child: Text(
          account.username[0].toUpperCase(),
          style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[600]),
        ),
      ),
      title: Text(
        account.username,
        style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '创建于: ${DateFormat('yyyy-MM-dd').format(account.createdAt)}',
        style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[500]),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete, color: Colors.red),
        onPressed: () => _deleteAccount(account.id, account.username),
        tooltip: '删除账号',
      ),
    );
  }
}
