import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/points_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/theme_provider.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../widgets/custom_card.dart';
import 'login_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showChangeUsernameDialog(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final result = await showDialog<AuthResult>(
      context: context,
      builder: (_) => _SingleFieldEditDialog(
        title: 'Change Username',
        hintText: 'New username',
        initialValue: auth.currentUser?.username ?? '',
        validator: (v) => (v == null || v.trim().length < 3)
            ? 'Minimum 3 characters'
            : null,
        onSave: (value) => auth.updateUsername(value),
      ),
    );

    if (result == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.success
              ? 'Username updated successfully.'
              : (result.errorMessage ?? 'Could not update username.'),
        ),
      ),
    );
  }

  Future<void> _showChangePhoneDialog(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final result = await showDialog<AuthResult>(
      context: context,
      builder: (_) => _SingleFieldEditDialog(
        title: 'Change Phone Number',
        hintText: 'New phone number',
        initialValue: auth.currentUser?.phone ?? '',
        keyboardType: TextInputType.phone,
        validator: (v) => (v == null || v.trim().isEmpty)
            ? 'Please enter a phone number'
            : null,
        onSave: (value) => auth.updatePhone(value),
      ),
    );

    if (result == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.success
              ? 'Phone number updated successfully.'
              : (result.errorMessage ?? 'Could not update phone number.'),
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final result = await showDialog<AuthResult>(
      context: context,
      builder: (_) => _ChangePasswordDialog(
        onSave: (currentPassword, newPassword) => auth.updatePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        ),
      ),
    );

    if (result == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.success
              ? 'Password updated successfully.'
              : (result.errorMessage ?? 'Could not update password.'),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Logout',
              style: TextStyle(color: AppColors.errorRed),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !context.mounted) return;
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    context.read<PointsProvider>().clearMemoryState();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          children: [
            Text(
              'Account Settings',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: secondaryColor,
              ),
            ),
            const SizedBox(height: 8),
            _SettingsNavRow(
              icon: Icons.person_outline_rounded,
              title: 'Change Username',
              onTap: () => _showChangeUsernameDialog(context),
            ),
            const SizedBox(height: 8),
            _SettingsNavRow(
              icon: Icons.lock_outline_rounded,
              title: 'Change Password',
              onTap: () => _showChangePasswordDialog(context),
            ),
            const SizedBox(height: 8),
            _SettingsNavRow(
              icon: Icons.phone_outlined,
              title: 'Change Phone Number',
              onTap: () => _showChangePhoneDialog(context),
            ),

            const SizedBox(height: 22),
            Text(
              'Appearance',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: secondaryColor,
              ),
            ),
            const SizedBox(height: 8),
            _ThemeSwitchRow(
              icon: Icons.light_mode_outlined,
              title: 'Light Mode',
              isSelected: themeProvider.themeMode == ThemeMode.light,
              onChanged: (_) => themeProvider.setThemeMode(ThemeMode.light),
            ),
            const SizedBox(height: 8),
            _ThemeSwitchRow(
              icon: Icons.dark_mode_outlined,
              title: 'Dark Mode',
              isSelected: themeProvider.themeMode == ThemeMode.dark,
              onChanged: (_) => themeProvider.setThemeMode(ThemeMode.dark),
            ),
            const SizedBox(height: 8),
            _ThemeSwitchRow(
              icon: Icons.brightness_auto_outlined,
              title: 'System Default',
              isSelected: themeProvider.themeMode == ThemeMode.system,
              onChanged: (_) => themeProvider.setThemeMode(ThemeMode.system),
            ),

            const SizedBox(height: 22),
            Text(
              'Additional Settings',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: secondaryColor,
              ),
            ),
            const SizedBox(height: 8),
            CustomCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.primaryGreen,
                    size: 22,
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'Notifications',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Switch(
                    value: settingsProvider.notificationsEnabled,
                    activeThumbColor: AppColors.white,
                    activeTrackColor: AppColors.primaryGreen,
                    onChanged: settingsProvider.setNotificationsEnabled,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            CustomCard(
              onTap: () => _confirmLogout(context),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: const Row(
                children: [
                  Icon(
                    Icons.logout_rounded,
                    color: AppColors.errorRed,
                    size: 22,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Logout',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.errorRed,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SingleFieldEditDialog extends StatefulWidget {
  final String title;
  final String hintText;
  final String initialValue;
  final TextInputType? keyboardType;
  final String? Function(String?) validator;
  final Future<AuthResult> Function(String value) onSave;

  const _SingleFieldEditDialog({
    required this.title,
    required this.hintText,
    required this.initialValue,
    required this.validator,
    required this.onSave,
    this.keyboardType,
  });

  @override
  State<_SingleFieldEditDialog> createState() => _SingleFieldEditDialogState();
}

class _SingleFieldEditDialogState extends State<_SingleFieldEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final result = await widget.onSave(_controller.text);
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          keyboardType: widget.keyboardType,
          decoration: InputDecoration(hintText: widget.hintText),
          validator: widget.validator,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _isSaving ? null : _submit,
          child: Text(_isSaving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  final Future<AuthResult> Function(
    String currentPassword,
    String newPassword,
  ) onSave;

  const _ChangePasswordDialog({required this.onSave});

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final result = await widget.onSave(_currentCtrl.text, _newCtrl.text);
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change Password'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'Current password'),
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _newCtrl,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'New password'),
              validator: (v) => (v == null || v.length < 6)
                  ? 'Minimum 6 characters'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _isSaving ? null : _submit,
          child: Text(_isSaving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _SettingsNavRow({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;

    return CustomCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryGreen, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: secondaryColor),
        ],
      ),
    );
  }
}

class _ThemeSwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool isSelected;
  final ValueChanged<bool> onChanged;

  const _ThemeSwitchRow({
    required this.icon,
    required this.title,
    required this.isSelected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      onTap: () => onChanged(true),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryGreen, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          Switch(
            value: isSelected,
            activeThumbColor: AppColors.white,
            activeTrackColor: AppColors.primaryGreen,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
