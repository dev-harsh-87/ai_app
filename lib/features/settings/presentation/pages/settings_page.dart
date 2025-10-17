import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../theme/presentation/bloc/theme_bloc.dart';
import '../../../theme/presentation/bloc/theme_state.dart';
import '../../../theme/presentation/bloc/theme_event.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../expenses/presentation/bloc/expense_bloc.dart';
import '../../../expenses/presentation/bloc/expense_state.dart';
import '../../../expenses/presentation/bloc/expense_event.dart';
import '../../../analytics/presentation/bloc/analytics_bloc.dart';
import '../../../analytics/presentation/bloc/analytics_event.dart';
import '../../../expenses/data/models/expense_model.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/services/export_service.dart';
import '../../../../core/services/currency_conversion_service.dart';
import '../bloc/currency_bloc.dart';
import '../bloc/currency_event.dart';
import '../bloc/currency_state.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late SettingsService _settingsService;

  @override
  void initState() {
    super.initState();
    _initializeSettings();
  }

  Future<void> _initializeSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _settingsService = SettingsService(prefs: prefs);
    // Settings loaded from service
  }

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
      extendBody: true,
      extendBodyBehindAppBar: true,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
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
                    padding: EdgeInsets.all(16.w),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Appearance Section
                        _buildSectionHeader(context, 'Appearance', Icons.palette_outlined),
                        SizedBox(height: 8.h),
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
                        SizedBox(height: 24.h),

                        // Account Section
                        _buildSectionHeader(context, 'Account', Icons.person_outline),
                        SizedBox(height: 8.h),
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
                                onTap: () => context.push('/profile'),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 24.h),

                        // Currency Section
                        _buildSectionHeader(context, 'Currency', Icons.attach_money_outlined),
                        SizedBox(height: 8.h),
                        _buildModernCard(
                          context,
                          child: BlocBuilder<CurrencyBloc, CurrencyState>(
                            builder: (context, state) {
                              if (state is CurrencyLoaded) {
                                return _buildNavigationTile(
                                  context,
                                  icon: Icons.monetization_on_outlined,
                                  iconColor: Colors.green,
                                  title: 'Selected Currency',
                                  subtitle: '${state.selectedCurrency.name} (${state.selectedCurrency.symbol})',
                                  onTap: () => _showCurrencySelector(context, state),
                                );
                              } else if (state is CurrencyLoading) {
                                return _buildSettingsTile(
                                  context,
                                  icon: Icons.monetization_on_outlined,
                                  iconColor: Colors.green,
                                  title: 'Selected Currency',
                                  subtitle: 'Loading...',
                                  trailing: const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                );
                              } else {
                                return _buildNavigationTile(
                                  context,
                                  icon: Icons.monetization_on_outlined,
                                  iconColor: Colors.green,
                                  title: 'Selected Currency',
                                  subtitle: 'Indian Rupee (₹)',
                                  onTap: () {
                                    context.read<CurrencyBloc>().add(CurrencyLoadRequested());
                                  },
                                );
                              }
                            },
                          ),
                        ),
                        SizedBox(height: 24.h),

                        // Notifications Section
                        // _buildSectionHeader(context, 'Notifications', Icons.notifications_outlined),
                        // const SizedBox(height: 8),
                        // _buildModernCard(
                        //   context,
                        //   child: Column(
                        //     children: [
                        //       _buildSettingsTile(
                        //         context,
                        //         icon: Icons.notifications_active_outlined,
                        //         iconColor: Colors.orange,
                        //         title: 'Expense Reminders',
                        //         subtitle: 'Daily reminders to log expenses',
                        //         trailing: Switch(
                        //           value: _expenseReminders,
                        //           onChanged: (value) async {
                        //             await _settingsService.setExpenseReminders(value);
                        //             if (mounted) {
                        //               setState(() {
                        //                 _expenseReminders = value;
                        //               });
                        //               _showSnackBar(
                        //                 context,
                        //                 'Expense reminders ${value ? 'enabled' : 'disabled'}',
                        //                 Icons.notifications,
                        //               );
                        //             }
                        //           },
                        //         ),
                        //       ),
                        //       _buildDivider(context),
                        //       _buildSettingsTile(
                        //         context,
                        //         icon: Icons.warning_amber_outlined,
                        //         iconColor: Colors.red,
                        //         title: 'Budget Alerts',
                        //         subtitle: 'Alerts when exceeding budgets',
                        //         trailing: Switch(
                        //           value: _budgetAlerts,
                        //           onChanged: (value) async {
                        //             await _settingsService.setBudgetAlerts(value);
                        //             if (mounted) {
                        //               setState(() {
                        //                 _budgetAlerts = value;
                        //               });
                        //               _showSnackBar(
                        //                 context,
                        //                 'Budget alerts ${value ? 'enabled' : 'disabled'}',
                        //                 Icons.warning,
                        //               );
                        //             }
                        //           },
                        //         ),
                        //       ),
                        //       _buildDivider(context),
                        //       _buildSettingsTile(
                        //         context,
                        //         icon: Icons.email_outlined,
                        //         iconColor: Colors.teal,
                        //         title: 'Email Notifications',
                        //         subtitle: 'Monthly reports and summaries',
                        //         trailing: Switch(
                        //           value: _emailNotifications,
                        //           onChanged: (value) async {
                        //             await _settingsService.setEmailNotifications(value);
                        //             if (mounted) {
                        //               setState(() {
                        //                 _emailNotifications = value;
                        //               });
                        //               _showSnackBar(
                        //                 context,
                        //                 'Email notifications ${value ? 'enabled' : 'disabled'}',
                        //                 Icons.email,
                        //               );
                        //             }
                        //           },
                        //         ),
                        //       ),
                        //     ],
                        //   ),
                        // ),
                        // const SizedBox(height: 24),

                        // Data & Privacy Section
                        _buildSectionHeader(context, 'Data & Privacy', Icons.security),
                        SizedBox(height: 8.h),
                        _buildModernCard(
                          context,
                          child: Column(
                            children: [
                              // _buildNavigationTile(
                              //   context,
                              //   icon: Icons.file_download_outlined,
                              //   iconColor: Colors.blue,
                              //   title: 'Export Data',
                              //   subtitle: 'Download your expense data',
                              //   onTap: () => _showWorkingExportDialog(context),
                              // ),
                              // _buildDivider(context),
                              _buildNavigationTile(
                                context,
                                icon: Icons.delete_outline,
                                iconColor: Colors.red,
                                title: 'Delete All Data',
                                subtitle: 'Permanently remove all data',
                                onTap: () => _showWorkingDeleteDataDialog(context),
                              ),
                              _buildDivider(context),
                              _buildNavigationTile(
                                context,
                                icon: Icons.privacy_tip_outlined,
                                iconColor: Colors.indigo,
                                title: 'Privacy Policy',
                                subtitle: 'Read our privacy policy',
                                onTap: () => context.push('/privacy-policy'),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 24.h),

                        // Support Section
                        _buildSectionHeader(context, 'Support', Icons.help_outline),
                        SizedBox(height: 8.h),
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
                                onTap: () => context.push('/help-center'),
                              ),
                              _buildDivider(context),
                              _buildNavigationTile(
                                context,
                                icon: Icons.feedback_outlined,
                                iconColor: Colors.pink,
                                title: 'Send Feedback',
                                subtitle: 'Share your thoughts with us',
                                onTap: () => _showWorkingFeedbackDialog(context),
                              ),
                              _buildDivider(context),
                              _buildNavigationTile(
                                context,
                                icon: Icons.star_outline,
                                iconColor: Colors.amber,
                                title: 'Rate App',
                                subtitle: 'Rate us on the app store',
                                onTap: () => _launchAppStore(context),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 24.h),

                        // About Section
                        _buildSectionHeader(context, 'About', Icons.info_outline),
                        SizedBox(height: 8.h),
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
                                onTap: () => context.push('/terms-of-service'),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 24.h),

                        // Sign Out Button
                        _buildModernCard(
                          context,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _showSignOutDialog(context),
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(10.w),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.errorContainer,
                                        borderRadius: BorderRadius.circular(12.r),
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
            ),
            //_buildBannerAdSection(),
          ],
        ),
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
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.05),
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
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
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
              color: iconColor.withValues(alpha: 0.1),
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
        color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Transaction Tracker',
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
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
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
          'A comprehensive transaction tracking application built with Flutter and Firebase.',
        ),
        const SizedBox(height: 16),
        const Text(
          'Features:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildFeatureItem('Track daily transactions'),
        _buildFeatureItem('Categorize spending'),
        _buildFeatureItem('View detailed analytics'),
        //_buildFeatureItem('Export data'),
        _buildFeatureItem('Dark/Light theme'),
        const SizedBox(height: 16),
        Text(
          '© 2024 Transaction Tracker. All rights reserved.',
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

  void _showWorkingExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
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
            const Text('Choose the format for your transaction data export:'),
            SizedBox(height: 16.h),
            _buildWorkingExportOption(
              context,
              icon: Icons.table_chart,
              title: 'CSV Format',
              subtitle: 'Spreadsheet compatible',
              onTap: () => _exportData(context, 'csv'),
            ),
            const SizedBox(height: 8),
            _buildWorkingExportOption(
              context,
              icon: Icons.picture_as_pdf,
              title: 'PDF Format',
              subtitle: 'Printable document',
              onTap: () => _exportData(context, 'pdf'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkingExportOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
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
        ),
      ),
    );
  }

  void _exportData(BuildContext context, String format) async {
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    navigator.pop(); // close export dialog

    // show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Exporting data...'),
          ],
        ),
      ),
    );

    try {
      final blocState = context.read<ExpenseBloc>().state;
      List<ExpenseModel> expenses = [];

      if (blocState is ExpenseLoaded) {
        expenses = blocState.expenses;
      } else {
        context.read<ExpenseBloc>().add(const ExpenseLoadRequested());
        await Future.delayed(const Duration(seconds: 2));
        final current = context.read<ExpenseBloc>().state;
        if (current is ExpenseLoaded) expenses = current.expenses;
      }

      if (expenses.isEmpty) {
        navigator.pop();
        scaffoldMessenger.showSnackBar(
          const SnackBar(content: Text('No transaction data to export')),
        );
        return;
      }

      // Export file
      String filePath = format == 'csv'
          ? await ExportService.exportToCSV(expenses)
          : await ExportService.exportToPDF(expenses);

      if (navigator.mounted) navigator.pop();

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Export successful! Saved at: $filePath'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      navigator.pop();
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showWorkingDeleteDataDialog(BuildContext context) {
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
              'This will permanently delete all your transaction data. This action cannot be undone.',
            ),
            SizedBox(height: 16.h),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).colorScheme.error.withValues(alpha: 0.3),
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
              _deleteAllData(context);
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

  void _deleteAllData(BuildContext context) async {
    if (!mounted) return;
    
    // Show loading
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    try {
      // Clear settings
      await _settingsService.clearAllSettings();
      
      // Delete all expenses
      if (mounted) {
        context.read<ExpenseBloc>().add(const ExpenseDeleteAllRequested());
      }
      
      if (mounted) {
        Navigator.of(context).pop(); // Close loading
        _showSnackBar(context, 'All data deleted successfully', Icons.check_circle);
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close loading
        _showSnackBar(context, 'Failed to delete data: ${e.toString()}', Icons.error);
      }
    }
  }

  void _showWorkingFeedbackDialog(BuildContext context) {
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
                color: Colors.pink.withValues(alpha: 0.1),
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
            SizedBox(height: 16.h),
            TextField(
              controller: feedbackController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Enter your feedback here...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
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
              _sendFeedback(context, feedbackController.text);
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  void _sendFeedback(BuildContext context, String feedback) async {
    if (feedback.trim().isEmpty) {
      if (mounted) {
        _showSnackBar(context, 'Please enter your feedback', Icons.warning);
      }
      return;
    }

    try {
      // In a real app, you would send this to your backend
      // For now, we'll just show a success message
      await Future.delayed(const Duration(seconds: 1)); // Simulate network call
      
      if (mounted) {
        _showSnackBar(context, 'Thank you for your feedback!', Icons.check_circle);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(context, 'Failed to send feedback', Icons.error);
      }
    }
  }

  void _launchAppStore(BuildContext context) async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final packageName = packageInfo.packageName;

      debugPrint('PACKAGE NAME $packageInfo');
      // Construct URLs dynamically
      final iosUrl = 'https://apps.apple.com/app/spendo'; // Replace with your real iOS App Store link when available
      final androidUrl = 'https://play.google.com/store/apps/details?id=$packageName';

      // Choose URL based on platform
      final Uri uri = Uri.parse(
        defaultTargetPlatform == TargetPlatform.iOS ? iosUrl : androidUrl,
      );

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          _showSnackBar(context, 'Could not open app store', Icons.error);
        }
      }
    } catch (e) {
      if (context.mounted) {
        debugPrint('🔥 Launch error: $e');
        _showSnackBar(context, 'App store feature coming soon!', Icons.info);
      }
    }
  }

  void _showExportSuccessDialog(BuildContext context, String filePath, String format) {
    final fileName = filePath.split('/').last;
    final directory = filePath.replaceAll('/$fileName', '');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.check_circle, color: Colors.green),
            ),
            const SizedBox(width: 12),
            const Text('Export Successful'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your $format file has been saved successfully!',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            SizedBox(height: 16.h),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.folder_outlined,
                        size: 20,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'File Location:',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Downloads folder',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fileName,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You can find this file in your device\'s Downloads folder or file manager.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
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
            child: const Text('OK'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Show snackbar with additional info
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('File saved to Downloads: $fileName'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  action: SnackBarAction(
                    label: 'Share',
                    onPressed: () async {
                      await Share.shareXFiles([XFile(filePath)]);
                    },
                  ),
                ),
              );
            },
            child: const Text('View Details'),
          ),
        ],
      ),
    );
  }

  void _showCurrencySelector(BuildContext context, CurrencyLoaded state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.monetization_on_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Currency',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Choose your preferred currency',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              // Currency List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: state.availableCurrencies.length,
                  itemBuilder: (context, index) {
                    final currency = state.availableCurrencies[index];
                    final isSelected = currency.code == state.selectedCurrency.code;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primaryContainer
                            : Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
                                : Theme.of(context).colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Center(
                            child: Text(
                              currency.symbol,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          currency.name,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            color: isSelected
                                ? Theme.of(context).colorScheme.onPrimaryContainer
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          '${currency.code} • ${currency.symbol}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: isSelected
                                ? Theme.of(context).colorScheme.onPrimaryContainer.withValues(alpha: 0.7)
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        onTap: () {
                          context.read<CurrencyBloc>().add(
                            CurrencyChangeRequested(currency: currency),
                          );
                          
                          // Refresh all expense data to update currency display
                          context.read<ExpenseBloc>().add(ExpenseLoadRequested());
                          
                          // Refresh analytics data to update currency display
                          final now = DateTime.now();
                          context.read<AnalyticsBloc>().add(
                            AnalyticsMonthlyRequested(year: now.year, month: now.month),
                          );
                          context.read<AnalyticsBloc>().add(
                            AnalyticsCategoryRequested(),
                          );
                          
                          Navigator.of(context).pop();
                          _showSnackBar(
                            context,
                            'Currency changed to ${currency.name} - All data refreshed',
                            Icons.monetization_on,
                          );
                        },
                      ),
                    );
                  },
                ),
              ),

              // Bottom padding
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}