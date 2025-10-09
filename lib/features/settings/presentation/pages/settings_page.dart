import 'dart:io';

import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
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
import '../../../expenses/data/models/expense_model.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/services/export_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late SettingsService _settingsService;

  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;
  bool _isLoadingAd = false;
  int _loadAttempts = 0;
  static const int _maxLoadAttempts = 3;

  bool _expenseReminders = true;
  bool _budgetAlerts = false;
  bool _emailNotifications = true;

  @override
  void initState() {
    super.initState();
    _initializeSettings();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _loadBannerAd();
      }
    });
  }

  Future<void> _initializeSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _settingsService = SettingsService(prefs: prefs);
    setState(() {
      _expenseReminders = _settingsService.expenseReminders;
      _budgetAlerts = _settingsService.budgetAlerts;
      _emailNotifications = _settingsService.emailNotifications;
    });
  }

  void _loadBannerAd() {
    if (_isLoadingAd || _loadAttempts >= _maxLoadAttempts) {
      debugPrint('⚠️ Ad loading skipped. isLoading: $_isLoadingAd, attempts: $_loadAttempts');
      return;
    }

    _isLoadingAd = true;
    _loadAttempts++;

    debugPrint('🔄 Loading banner ad... (Attempt $_loadAttempts/$_maxLoadAttempts)');

    // Dispose previous ad if exists
    _bannerAd?.dispose();

    _bannerAd = BannerAd(
      adUnitId: _getAdUnitId(),
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint('✅ Banner Ad loaded successfully on attempt $_loadAttempts');
          if (mounted) {
            setState(() {
              _isBannerLoaded = true;
              _isLoadingAd = false;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('❌ Banner Ad failed to load (Attempt $_loadAttempts)');
          debugPrint('Error Code: ${error.code} - ${_getErrorMessage(error.code)}');
          debugPrint('Error Message: ${error.message}');
          debugPrint('Error Domain: ${error.domain}');

          _isLoadingAd = false;
          ad.dispose();

          // Retry with exponential backoff
          if (_loadAttempts < _maxLoadAttempts) {
            final delaySeconds = _loadAttempts * 30; // 30s, 60s, 90s
            debugPrint('🔄 Retrying in $delaySeconds seconds...');

            Future.delayed(Duration(seconds: delaySeconds), () {
              if (mounted && !_isBannerLoaded) {
                _loadBannerAd();
              }
            });
          } else {
            debugPrint('⛔ Max retry attempts reached. Giving up on ads.');
          }
        },
        onAdOpened: (ad) => debugPrint('📖 Banner Ad opened'),
        onAdClosed: (ad) => debugPrint('📕 Banner Ad closed'),
        onAdImpression: (ad) => debugPrint('👁️ Banner Ad impression recorded'),
        onAdWillDismissScreen: (ad) => debugPrint('⬇️ Banner Ad will dismiss screen'),
        onPaidEvent: (ad, valueMicros, precision, currencyCode) {
          debugPrint('💰 Paid event: $valueMicros $currencyCode');
        },
      ),
    )..load();
  }

  String _getAdUnitId() {
    // Use different test ad unit IDs for different platforms
    if (Platform.isAndroid) {
      return AppFormatters.androidBannerId;
    } else if (Platform.isIOS) {
      return AppFormatters.iosBannerId;
    }
    throw UnsupportedError('Unsupported platform');
  }

  String _getErrorMessage(int code) {
    switch (code) {
      case 0:
        return 'Internal error';
      case 1:
        return 'Invalid request';
      case 2:
        return 'Network error';
      case 3:
        return 'No fill (no ads available)';
      case 4:
        return 'Invalid ad unit ID';
      case 5:
        return 'Ad already loaded';
      default:
        return 'Unknown error';
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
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
      body: Column(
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
                              onTap: () => context.push('/profile'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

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
                      _buildSectionHeader(context, 'Data & Privacy', Icons.shield_outlined),
                      const SizedBox(height: 8),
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
                              onTap: () => _showPrivacyPolicyDialog(context),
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
                              onTap: () => _showHelpCenterDialog(context),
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
                              onTap: () => _launchAppStore(),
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
                              onTap: () => _showTermsOfServiceDialog(context),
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
          ),
          //_buildBannerAdSection(),
        ],
      ),
    );
  }

  Widget _buildBannerAdSection() {
    if (_isBannerLoaded && _bannerAd != null) {
      return Container(
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: AdWidget(ad: _bannerAd!),
      );
    } else if (_isLoadingAd || _loadAttempts < _maxLoadAttempts) {
      // Show loading placeholder
      return SizedBox.shrink();
    } else {
      // Max attempts reached - show nothing or error message
      return const SizedBox.shrink();

      // Or show an error message (optional):
      // return Container(
      //   alignment: Alignment.center,
      //   padding: const EdgeInsets.all(16),
      //   child: Text(
      //     'Ads unavailable',
      //     style: TextStyle(color: Colors.grey[400], fontSize: 12),
      //   ),
      // );
    }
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
          const SnackBar(content: Text('No expense data to export')),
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

  void _launchAppStore() async {
    try {
      // For iOS App Store
      const iosUrl = 'https://apps.apple.com/app/expense-tracker';
      // For Google Play Store
      const androidUrl = 'https://play.google.com/store/apps/details?id=com.example.expense_tracker';
      
      // Try to launch the appropriate store
      final Uri uri = Uri.parse(defaultTargetPlatform == TargetPlatform.iOS ? iosUrl : androidUrl);
      
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          _showSnackBar(context, 'Could not open app store', Icons.error);
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(context, 'App store feature coming soon!', Icons.info);
      }
    }
  }

  void _showPrivacyPolicyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.privacy_tip, color: Colors.indigo),
            ),
            const SizedBox(width: 12),
            const Text('Privacy Policy'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last updated: ${DateTime.now().year}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _buildPolicySection(
                  context,
                  'Information We Collect',
                  'We collect information you provide directly to us, such as when you create an account, add expenses, or contact us for support.',
                ),
                _buildPolicySection(
                  context,
                  'How We Use Your Information',
                  'We use the information we collect to provide, maintain, and improve our services, process transactions, and communicate with you.',
                ),
                _buildPolicySection(
                  context,
                  'Data Security',
                  'We implement appropriate security measures to protect your personal information against unauthorized access, alteration, disclosure, or destruction.',
                ),
                _buildPolicySection(
                  context,
                  'Data Storage',
                  'Your expense data is stored securely using Firebase services with encryption in transit and at rest.',
                ),
                _buildPolicySection(
                  context,
                  'Your Rights',
                  'You have the right to access, update, or delete your personal information at any time through the app settings.',
                ),
                _buildPolicySection(
                  context,
                  'Contact Us',
                  'If you have any questions about this Privacy Policy, please contact us through the feedback option in settings.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildPolicySection(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  void _showHelpCenterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.cyan.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.support_agent, color: Colors.cyan),
            ),
            const SizedBox(width: 12),
            const Text('Help Center'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHelpSection(
                  context,
                  'Getting Started',
                  [
                    'Create your account to start tracking expenses',
                    'Add your first expense using the + button',
                    'Categorize expenses for better organization',
                    'Set up budgets to track spending limits',
                  ],
                ),
                _buildHelpSection(
                  context,
                  'Managing Expenses',
                  [
                    'Tap any expense to view or edit details',
                    'Swipe left on expenses to delete them',
                    'Use filters to find specific expenses',
                    'Search by title, description, or category',
                  ],
                ),
                _buildHelpSection(
                  context,
                  'Reports & Analytics',
                  [
                    'View spending trends in the Analytics tab',
                    'Export data as CSV or PDF from Settings',
                    'Track category-wise spending patterns',
                    'Monitor monthly and yearly summaries',
                  ],
                ),
                _buildHelpSection(
                  context,
                  'Account & Settings',
                  [
                    'Update profile information in Profile tab',
                    'Toggle dark/light theme in Settings',
                    'Enable notifications for reminders',
                    'Backup data is automatically synced',
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.contact_support,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Need More Help?',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: Theme.of(context).colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Use the "Send Feedback" option to contact our support team directly.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpSection(BuildContext context, String title, List<String> items) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          )).toList(),
        ],
      ),
    );
  }

  void _showTermsOfServiceDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.deepOrange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.description, color: Colors.deepOrange),
            ),
            const SizedBox(width: 12),
            const Text('Terms of Service'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last updated: ${DateTime.now().year}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _buildTermsSection(
                  context,
                  'Acceptance of Terms',
                  'By using the Expense Tracker app, you agree to be bound by these Terms of Service and all applicable laws and regulations.',
                ),
                _buildTermsSection(
                  context,
                  'Use License',
                  'Permission is granted to temporarily use the app for personal, non-commercial transitory viewing only. This license shall automatically terminate if you violate any of these restrictions.',
                ),
                _buildTermsSection(
                  context,
                  'User Account',
                  'You are responsible for safeguarding the password and for all activities that occur under your account. You agree to notify us immediately of any unauthorized use.',
                ),
                _buildTermsSection(
                  context,
                  'Privacy',
                  'Your privacy is important to us. Please review our Privacy Policy, which also governs your use of the app, to understand our practices.',
                ),
                _buildTermsSection(
                  context,
                  'Prohibited Uses',
                  'You may not use the app for any unlawful purpose or to solicit others to perform unlawful acts. You may not violate any international, federal, provincial, or state regulations, rules, or laws.',
                ),
                _buildTermsSection(
                  context,
                  'Service Availability',
                  'We reserve the right to modify or discontinue the service at any time without notice. We shall not be liable to you or any third party for any modification, suspension, or discontinuance.',
                ),
                _buildTermsSection(
                  context,
                  'Limitation of Liability',
                  'In no event shall the app or its suppliers be liable for any damages arising out of the use or inability to use the app.',
                ),
                _buildTermsSection(
                  context,
                  'Contact Information',
                  'If you have any questions about these Terms of Service, please contact us through the feedback option in the app.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsSection(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  void _showFirestoreIndexDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.warning, color: Colors.orange),
            ),
            const SizedBox(width: 12),
            const Text('Database Setup Required'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The export feature requires a database index to be created. This is a one-time setup.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 20,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'What to do:',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '1. Contact the app developer to set up the database index\n2. Or try exporting again in a few minutes\n3. The index will be created automatically',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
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
              _showWorkingFeedbackDialog(context);
            },
            child: const Text('Contact Support'),
          ),
        ],
      ),
    );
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
                color: Colors.green.withOpacity(0.1),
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
            const SizedBox(height: 16),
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
            const SizedBox(height: 16),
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
}