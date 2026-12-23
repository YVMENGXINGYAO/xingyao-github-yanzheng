import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../models/github_account.dart';
import '../services/storage_service.dart';
import '../utils/totp_service.dart';

class AddAccountScreen extends StatefulWidget {
  final VoidCallback onAccountAdded;

  const AddAccountScreen({super.key, required this.onAccountAdded});

  @override
  State<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends State<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _secretController = TextEditingController();
  final _confirmSecretController = TextEditingController();
  bool _showSecret = false;
  bool _isSaving = false;
  String _generatedSecret = '';

  @override
  void initState() {
    super.initState();
    _generatedSecret = TOTPService.generateSecret();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _secretController.dispose();
    _confirmSecretController.dispose();
    super.dispose();
  }

  void _generateNewSecret() {
    setState(() {
      _generatedSecret = TOTPService.generateSecret();
      _secretController.clear();
      _confirmSecretController.clear();
    });
  }

  Future<void> _saveAccount() async {
    if (!_formKey.currentState!.validate()) return;

    if (_secretController.text.trim() != _confirmSecretController.text.trim()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('验证码密钥不匹配')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final account = GitHubAccount(
      id: const Uuid().v4(),
      username: _usernameController.text.trim(),
      secret: _secretController.text.trim().toUpperCase().replaceAll(' ', ''),
      createdAt: DateTime.now(),
    );

    try {
      final success = await StorageService.addAccount(account);
      if (!mounted) return;
      if (success) {
        widget.onAccountAdded();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('保存失败，请重试')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('添加失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '添加 GitHub 账号',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),

              // GitHub 用户名
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'GitHub 用户名',
                  hintText: '例如: john-doe',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '请输入 GitHub 用户名';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 验证码密钥
              TextFormField(
                controller: _secretController,
                obscureText: !_showSecret,
                decoration: InputDecoration(
                  labelText: '验证码密钥',
                  hintText: 'Base32 编码的密钥',
                  prefixIcon: const Icon(Icons.vpn_key),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(_showSecret ? Icons.visibility_off : Icons.visibility),
                    onPressed: () {
                      setState(() {
                        _showSecret = !_showSecret;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '请输入验证码密钥';
                  }
                  if (value.trim().length != 16 && value.trim().length != 32) {
                    return '密钥长度应为 16 或 32 位';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Text(
                '提示: 从 GitHub 设置页面复制 "两步验证" 中的密钥',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),

              // 确认密钥
              TextFormField(
                controller: _confirmSecretController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: '确认密钥',
                  hintText: '再次输入密钥',
                  prefixIcon: Icon(Icons.check_circle),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '请确认密钥';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // 生成新密钥按钮
              OutlinedButton.icon(
                onPressed: _generateNewSecret,
                icon: const Icon(Icons.refresh),
                label: const Text('生成新的验证码密钥'),
              ),
              const SizedBox(height: 8),
              Text(
                '生成的密钥: $_generatedSecret',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // 保存按钮
              ElevatedButton(
                onPressed: _isSaving ? null : _saveAccount,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('保存账号'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
