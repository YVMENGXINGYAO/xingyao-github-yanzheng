import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/github_account.dart';
import '../services/storage_service.dart';
import '../utils/totp_service.dart';
import 'add_account_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<GitHubAccount> _accounts = [];
  StreamSubscription<List<GitHubAccount>>? _sub;
  Timer? _timer;
  int _secondsRemaining = 30;

  @override
  void initState() {
    super.initState();
    // 订阅本地账号数据流（增删改时自动刷新）
    _sub = StorageService.accountsStream.listen((accounts) {
      if (mounted) setState(() => _accounts = accounts);
    });
    StorageService.refresh(); // 读取本机数据
    _startTimer();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = TOTPService.secondsRemaining();
      if (mounted && remaining != _secondsRemaining) {
        setState(() => _secondsRemaining = remaining);
      }
    });
  }

  void _showAddAccountSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddAccountScreen(
        onAccountAdded: () => Navigator.pop(context),
      ),
    );
  }

  void _showSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'GitHub 2FA',
          style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        actions: [
          // 离线标识
          Tooltip(
            message: '离线模式：数据只保存在本机',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.phone_android_outlined,
                  size: 20, color: Colors.indigo[400]),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
          ),
        ],
      ),
      body: _accounts.isEmpty ? _buildEmptyState() : _buildAccountList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddAccountSheet,
        icon: const Icon(Icons.add),
        label: const Text('添加账号'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.qr_code_scanner, size: 100, color: Colors.grey[300]),
          const SizedBox(height: 20),
          Text(
            '还没有添加 GitHub 账号',
            style: GoogleFonts.inter(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 10),
          Text(
            '点击下方按钮添加，数据只保存在这台手机上',
            style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountList() {
    return Column(
      children: [
        // 倒计时指示条
        LinearProgressIndicator(
          value: _secondsRemaining / 30,
          backgroundColor: Colors.transparent,
          minHeight: 3,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: StorageService.refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _accounts.length,
              itemBuilder: (context, index) =>
                  _buildAccountCard(_accounts[index]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountCard(GitHubAccount account) {
    final code = TOTPService.generateTOTP(account.secret);
    // 每 3 位加一个空格，方便阅读
    final formatted = code.length == 6
        ? '${code.substring(0, 3)} ${code.substring(3)}'
        : code;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: Colors.grey[200],
              backgroundImage: account.avatarUrl != null
                  ? NetworkImage(account.avatarUrl!)
                  : null,
              child: account.avatarUrl == null
                  ? Text(
                      account.username[0].toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[600],
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.username,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        formatted,
                        style: GoogleFonts.inter(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                          color: Colors.indigo[700],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_secondsRemaining}s',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('验证码已复制')),
                );
              },
              tooltip: '复制验证码',
            ),
          ],
        ),
      ),
    );
  }
}
