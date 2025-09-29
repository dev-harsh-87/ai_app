import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/presentation/bloc/theme_bloc.dart';
import '../../../theme/presentation/bloc/theme_state.dart';
import '../../../theme/presentation/bloc/theme_event.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    void safePop() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      body: CustomScrollView(
        slivers: [
          // Modern App Bar
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: safePop,
            ),
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Settings',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primaryContainer,
                      Theme.of(context).colorScheme.surfaceContainerLowest,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),

          // Content
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Appearance Section
                _buildSectionHeader(context, 'Appearance', Icons.palette_outlined),
                const SizedBox(height: 8),
                _buildModernCard(
                  context,
                  child: BlocBuilder<ThemeBloc, ThemeState>(
                    builder: (context, state) {
                      return _buildSettingsTile(
                        context,
                        icon: state.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                        iconColor: state.isDarkMode ? Colors.indigo : Colors.amber,
                        title: 'Dark Mode',
                        subtitle: state.isDarkMode ? 'Using dark theme' : 'Using light theme',
                        trailing: Switch(
                          value: state.isDarkMode,
                          onChanged: (value) {
                            context.read<ThemeBloc>().add(ThemeToggled());
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // Account Section
                _buildSectionHeader(context, 'Account', Icons.person_outline),
                const SizedBox(height: 8),
                _buildModernCard(
                  context,
                  child: Column(
                    children: [
                      _buildNavigationTile(
                        context,
                        icon: Icons.account_circle_outlined,
                        iconColor: Colors.blue,
                        title: 'Profile',
                        subtitle: 'Manage your profile information',
                        onTap: () => context.go('/profile'),
                      ),
                      _buildDivider(context),
                      _buildNavigationTile(
                        context,
                        icon: Icons.security_outlined,
                        iconColor: Colors.green,
                        title: 'Security',
                        subtitle: 'Password and security settings',
                        onTap: () => _showComingSoonDialog(context, 'Security settings'),
                      ),
                      _buildDivider(context),
                      _buildNavigationTile(
                        context,
                        icon: Icons.backup_outlined,
                        iconColor: Colors.purple,
                        title: 'Backup & Sync',
                        subtitle: 'Data backup and synchronization',
                        onTap: () => _showComingSoonDialog(context, 'Backup & Sync'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Notifications Section
                _buildSectionHeader(context, 'Notifications', Icons.notifications_outlined),
                const SizedBox(height: 8),
                _buildModernCard(
                  context,
                  child: Column(
                    children: [
                      _buildSettingsTile(
                        context,
                        icon: Icons.notifications_active_outlined,
                        iconColor: Colors.orange,
                        title: 'Expense Reminders',
                        subtitle: 'Daily reminders to log expenses',
                        trailing: Switch(
                          value: true,
                          onChanged: (value) => _showComingSoonDialog(context, 'Notifications'),
                        ),
                      ),
                      _buildDivider(context),
                      _buildSettingsTile(
                        context,
                        icon: Icons.warning_amber_outlined,
                        iconColor: Colors.red,
                        title: 'Budget Alerts',
                        subtitle: 'Alerts when exceeding budgets',
                        trailing: Switch(
                          value: false,
                          onChanged: (value) => _showComingSoonDialog(context, 'Budget alerts'),
                        ),
                      ),
                      _buildDivider(context),
                      _buildSettingsTile(
                        context,
                        icon: Icons.email_outlined,
                        iconColor: Colors.teal,
                        title: 'Email Notifications',
                        subtitle: 'Monthly reports and summaries',
                        trailing: Switch(
                          value: true,
                          onChanged: (value) => _showComingSoonDialog(context, 'Email notifications'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Data & Privacy Section
                _buildSectionHeader(context, 'Data & Privacy', Icons.shield_outlined),
                const SizedBox(height: 8),
                _buildModernCard(
                  context,
                  child: Column(
                    children: [
                      _buildNavigationTile(
                        context,
                        icon: Icons.file_download_outlined,
                        iconColor: Colors.blue,
                        title: 'Export Data',
                        subtitle: 'Download your expense data',
                        onTap: () => _showExportDialog(context),
                      ),
                      _buildDivider(context),
                      _buildNavigationTile(
                        context,
                        icon: Icons.delete_outline,
                        iconColor: Colors.red,
                        title: 'Delete All Data',
                        subtitle: 'Permanently remove all data',
                        onTap: () => _showDeleteDataDialog(context),
                      ),
                      _buildDivider(context),
                      _buildNavigationTile(
                        context,
                        icon: Icons.privacy_tip_outlined,
                        iconColor: Colors.indigo,
                        title: 'Privacy Policy',
                        subtitle: 'Read our privacy policy',
                        onTap: () => _showComingSoonDialog(context, 'Privacy Policy'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Support Section
                _buildSectionHeader(context, 'Support', Icons.help_outline),
                const SizedBox(height: 8),
                _buildModernCard(
                  context,
                  child: Column(
                    children: [
                      _buildNavigationTile(
                        context,
                        icon: Icons.support_agent_outlined,
                        iconColor: Colors.cyan,
                        title: 'Help Center',
                        subtitle: 'Get help and support',
                        onTap: () => _showComingSoonDialog(context, 'Help Center'),
                      ),
                      _buildDivider(context),
                      _buildNavigationTile(
                        context,
                        icon: Icons.feedback_outlined,
                        iconColor: Colors.pink,
                        title: 'Send Feedback',
                        subtitle: 'Share your thoughts with us',
                        onTap: () => _showFeedbackDialog(context),
                      ),
                      _buildDivider(context),
                      _buildNavigationTile(
                        context,
                        icon: Icons.star_outline,
                        iconColor: Colors.amber,
                        title: 'Rate App',
                        subtitle: 'Rate us on the app store',
                        onTap: () => _showComingSoonDialog(context, 'App rating'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // About Section
                _buildSectionHeader(context, 'About', Icons.info_outline),
                const SizedBox(height: 8),
                _buildModernCard(
                  context,
                  child: Column(
                    children: [
                      _buildNavigationTile(
                        context,
                        icon: Icons.info_outlined,
                        iconColor: Colors.blueGrey,
                        title: 'About',
                        subtitle: 'Version 1.0.0',
                        onTap: () => _showAboutDialog(context),
                      ),
                      _buildDivider(context),
                      _buildNavigationTile(
                        context,
                        icon: Icons.description_outlined,
                        iconColor: Colors.deepOrange,
                        title: 'Terms of Service',
                        subtitle: 'Read our terms of service',
                        onTap: () => _showComingSoonDialog(context, 'Terms of Service'),
                      ),
                      _buildDivider(context),
                      _buildNavigationTile(
                        context,
                        icon: Icons.code_outlined,
                        iconColor: Colors.deepPurple,
                        title: 'Open Source Licenses',
                        subtitle: 'View third-party licenses',
                        onTap: () => _showComingSoonDialog(context, 'Licenses'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Sign Out Button
                _buildModernCard(
                  context,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _showSignOutDialog(context),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.logout,
                                size: 22,
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Sign Out',
                                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: Theme.of(context).colorScheme.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Sign out of your account',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernCard(BuildContext context, {required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildNavigationTile(
      BuildContext context, {
        required IconData icon,
        required Color iconColor,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
      }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsTile(
      BuildContext context, {
        required IconData icon,
        required Color iconColor,
        required String title,
        required String subtitle,
        required Widget trailing,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Divider(
        height: 1,
        color: Theme.of(context).dividerColor.withOpacity(0.3),
      ),
    );
  }

  void _showComingSoonDialog(BuildContext context, String feature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.schedule,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            const Text('Coming Soon'),
          ],
        ),
        content: Text('$feature will be available in a future update.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.file_download, color: Colors.blue),
            ),
            const SizedBox(width: 12),
            const Text('Export Data'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Choose the format for your expense data export:'),
            const SizedBox(height: 16),
            _buildExportOption(
              context,
              icon: Icons.table_chart,
              title: 'CSV Format',
              subtitle: 'Spreadsheet compatible',
            ),
            const SizedBox(height: 8),
            _buildExportOption(
              context,
              icon: Icons.picture_as_pdf,
              title: 'PDF Format',
              subtitle: 'Printable document',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showSnackBar(context, 'Export feature coming soon!', Icons.info);
            },
            child: const Text('Export'),
          ),
        ],
      ),
    );
  }

  Widget _buildExportOption(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String subtitle,
      }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDataDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.warning_amber,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(width: 12),
            const Text('Delete All Data'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will permanently delete all your expense data. This action cannot be undone.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).colorScheme.error.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Make sure to export your data before deleting',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showSnackBar(context, 'Data deletion feature coming soon!', Icons.info);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showFeedbackDialog(BuildContext context) {
    final feedbackController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.pink.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.feedback, color: Colors.pink),
            ),
            const SizedBox(width: 12),
            const Text('Send Feedback'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('We value your feedback! Let us know how we can improve.'),
            const SizedBox(height: 16),
            TextField(
              controller: feedbackController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Enter your feedback here...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showSnackBar(context, 'Thank you for your feedback!', Icons.check_circle);
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Expense Tracker',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.primaryContainer,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(
          Icons.account_balance_wallet,
          size: 32,
          color: Colors.white,
        ),
      ),
      children: [
        const SizedBox(height: 8),
        const Text(
          'A comprehensive expense tracking application built with Flutter and Firebase.',
        ),
        const SizedBox(height: 16),
        const Text(
          'Features:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildFeatureItem('Track daily expenses'),
        _buildFeatureItem('Categorize spending'),
        _buildFeatureItem('View detailed analytics'),
        _buildFeatureItem('Export data'),
        _buildFeatureItem('Dark/Light theme'),
        const SizedBox(height: 16),
        Text(
          '© 2024 Expense Tracker. All rights reserved.',
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.logout,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(width: 12),
            const Text('Sign Out'),
          ],
        ),
        content: const Text('Are you sure you want to sign out of your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<AuthBloc>().add(AuthLogoutRequested());
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(BuildContext context, String message, IconData icon) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}