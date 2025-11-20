import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../theme/presentation/bloc/theme_bloc.dart';
import '../../../theme/presentation/bloc/theme_state.dart';
import '../../../theme/presentation/bloc/theme_event.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../expenses/presentation/bloc/expense_bloc.dart';
import '../../../expenses/presentation/bloc/expense_event.dart';
import '../../../analytics/presentation/bloc/analytics_bloc.dart';
import '../../../analytics/presentation/bloc/analytics_event.dart';
import '../../../../core/services/settings_service.dart';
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
                    expandedHeight: 120.h,
                    pinned: true,
                    flexibleSpace: FlexibleSpaceBar(
                      title: Text(
                        'Settings',
                        style: TextStyle(fontSize: 20.sp, // Responsive font
                          fontWeight: FontWeight.w600,),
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

                        // Data & Privacy Section
                        _buildSectionHeader(context, 'Data & Privacy', Icons.security),
                        SizedBox(height: 8.h),
                        _buildModernCard(
                          context,
                          child: Column(
                            children: [
                              _buildNavigationTile(
                                context,
                                icon: Icons.person_remove_outlined,
                                iconColor: Colors.redAccent,
                                title: 'Delete Account',
                                subtitle: 'Permanently delete your account and data',
                                onTap: () => _showDeleteAccountDialog(context),
                              ),
                              _buildDivider(context),
                              // _buildNavigationTile(
                              //   context,
                              //   icon: Icons.delete_outline,
                              //   iconColor: Colors.red,
                              //   title: 'Delete All Data',
                              //   subtitle: 'Permanently remove all data',
                              //   onTap: () => _showWorkingDeleteDataDialog(context),
                              // ),
                              // _buildDivider(context),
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

  void _showDeleteAccountDialog(BuildContext context) {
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
              child: Icon(Icons.warning_amber, color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(width: 12),
            const Text('Delete Account'),
          ],
        ),
        content: const Text(
          'This will permanently delete your account and all related data. '
              'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              _deleteUserAccount(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteUserAccount(BuildContext context) async {
    if (!mounted) return;

    // Capture all context references at the very beginning
    final navigator = Navigator.of(context);
    final expenseBloc = context.read<ExpenseBloc>();
    final authBloc = context.read<AuthBloc>();
    final router = GoRouter.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      print('🔥 Starting account deletion process...');
      
      // Refresh current user to ensure we have the latest token
      await FirebaseAuth.instance.currentUser?.reload();
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        print('❌ No current user found');
        if (mounted) {
          navigator.pop();
          _showSnackBar(context, 'No user found to delete', Icons.error);
        }
        return;
      }

      print('✅ Current user found: ${user.uid}');
      print('🔍 User email: ${user.email}');
      print('🔍 User is anonymous: ${user.isAnonymous}');
      print('🔍 User access token: ${await user.getIdToken(false)}');

      // Check if user needs re-authentication (Firebase requirement)
      if (user.metadata.lastSignInTime != null && !user.isAnonymous) {
        final timeSinceLastSignIn = DateTime.now().difference(user.metadata.lastSignInTime!);
        print('⏰ Time since last sign in: ${timeSinceLastSignIn.inMinutes} minutes');
        
        if (timeSinceLastSignIn.inMinutes > 5) {
          print('🔒 Re-authentication required');
          if (mounted) {
            navigator.pop();
            _showReauthenticationDialog(context);
          }
          return;
        }
      }

      print('🗑️ Starting data deletion...');

      // Step 1: Delete user's expense data
      try {
        final userExpensesQuery = FirebaseFirestore.instance
            .collection('expenses')
            .where('userId', isEqualTo: user.uid);
        
        final expenseSnapshot = await userExpensesQuery.get();
        print('📊 Found ${expenseSnapshot.docs.length} expenses to delete');
        
        final batch = FirebaseFirestore.instance.batch();
        
        for (final doc in expenseSnapshot.docs) {
          batch.delete(doc.reference);
        }
        
        // Delete user document
        batch.delete(FirebaseFirestore.instance.collection('users').doc(user.uid));
        print('👤 Added user document to deletion batch');
        
        // Execute batch delete
        await batch.commit();
        print('✅ Firestore data deleted successfully');
      } catch (e) {
        print('⚠️ Firestore deletion error (continuing anyway): $e');
        // Continue with account deletion even if Firestore fails
      }

      // Step 2: Clear local data
      try {
        await _settingsService.clearAllSettings();
        print('✅ Local settings cleared');
      } catch (e) {
        print('⚠️ Settings clear error (continuing anyway): $e');
      }
      
      // Step 3: Clear expense bloc using captured reference
      try {
        expenseBloc.add(const ExpenseDeleteAllRequested());
        print('✅ Expense bloc cleared');
      } catch (e) {
        print('⚠️ Expense bloc clear error (continuing anyway): $e');
      }
      
      // Step 4: Close loading dialog early
      try {
        if (mounted) {
          navigator.pop();
          print('✅ Loading dialog closed');
        }
      } catch (e) {
        print('⚠️ Dialog close error (continuing anyway): $e');
      }
      
      // Step 5: Delete Firebase Auth account
      print('🔥 Attempting to delete Firebase Auth account...');
      await _deleteFirebaseAuthAccount(user);
      
      print('🔄 Account deletion completed, handling UI...');
      
      // Step 6: Handle auth state and navigation using captured references
      try {
        authBloc.add(AuthLogoutRequested());
        print('✅ Auth logout requested');
      } catch (e) {
        print('⚠️ Auth logout error (continuing anyway): $e');
      }
      
      try {
        router.go('/login');
        print('✅ Navigated to login');
      } catch (e) {
        print('⚠️ Navigation error (continuing anyway): $e');
      }
      
      try {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12.w),
                const Expanded(child: Text('Account deleted successfully')),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        print('✅ Success message shown');
      } catch (e) {
        print('⚠️ Snackbar error (continuing anyway): $e');
      }
      
    } on FirebaseAuthException catch (e) {
      print('❌ FirebaseAuthException: ${e.code} - ${e.message}');
      try {
        if (mounted) {
          navigator.pop();
          _handleDeleteAccountError(context, e);
        }
      } catch (contextError) {
        print('⚠️ Error dialog context error: $contextError');
      }
    } catch (e) {
      print('❌ General Exception: $e');
      try {
        if (mounted) {
          navigator.pop();
          _showSnackBar(context, 'Failed to delete account: ${e.toString()}', Icons.error);
        }
      } catch (contextError) {
        print('⚠️ Error snackbar context error: $contextError');
      }
    }
  }

  Future<void> _deleteFirebaseAuthAccount(User user) async {
    int maxRetries = 3;
    int currentRetry = 0;
    
    while (currentRetry < maxRetries) {
      try {
        print('🔥 Delete attempt ${currentRetry + 1}/$maxRetries');
        
        // Ensure user has fresh token
        await user.reload();
        final token = await user.getIdToken(true); // Force refresh
        print('🔑 Fresh token obtained: ${token?.substring(0, 20) ?? 'null'}...');
        
        // Attempt deletion
        await user.delete();
        print('✅ Firebase Auth account deleted successfully on attempt ${currentRetry + 1}');
        return;
        
      } on FirebaseAuthException catch (e) {
        currentRetry++;
        print('❌ Delete attempt ${currentRetry} failed: ${e.code} - ${e.message}');
        
        if (e.code == 'requires-recent-login') {
          // This requires user interaction, so don't retry
          throw e;
        }
        
        if (currentRetry >= maxRetries) {
          print('❌ All retry attempts exhausted');
          throw e;
        }
        
        // Wait before retry
        await Future.delayed(Duration(seconds: currentRetry));
        print('🔄 Retrying in ${currentRetry} seconds...');
      }
    }
  }

  void _handleDeleteAccountError(BuildContext context, FirebaseAuthException e) {
    print('🚨 Firebase Auth Error Code: ${e.code}');
    print('🚨 Firebase Auth Error Message: ${e.message}');
    
    String errorMessage;
    IconData icon;

    switch (e.code) {
      case 'requires-recent-login':
        print('🔒 Re-authentication required, showing dialog...');
        _showReauthenticationDialog(context);
        return;
      case 'user-not-found':
        errorMessage = 'User account not found';
        icon = Icons.person_off;
        break;
      case 'user-disabled':
        errorMessage = 'User account has been disabled';
        icon = Icons.block;
        break;
      case 'too-many-requests':
        errorMessage = 'Too many requests. Please try again later';
        icon = Icons.timer;
        break;
      case 'network-request-failed':
        errorMessage = 'Network error. Please check your connection and try again';
        icon = Icons.wifi_off;
        break;
      case 'internal-error':
        errorMessage = 'Internal error occurred. Please try again';
        icon = Icons.error_outline;
        break;
      case 'invalid-user-token':
      case 'user-token-expired':
        errorMessage = 'Session expired. Please sign in again and try deletion';
        icon = Icons.access_time;
        break;
      case 'operation-not-allowed':
        errorMessage = 'Account deletion is not allowed. Contact support';
        icon = Icons.block;
        break;
      default:
        errorMessage = 'Failed to delete account: ${e.message ?? e.code}';
        icon = Icons.error;
    }

    print('📱 Showing error message: $errorMessage');
    _showSnackBar(context, errorMessage, icon);
  }

  void _showReauthenticationDialog(BuildContext context) {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.security, color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(width: 12),
              const Text('Verify Identity'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'For security reasons, please re-enter your credentials to delete your account.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                enabled: !isLoading,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                enabled: !isLoading,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isLoading ? null : () async {
                setState(() => isLoading = true);
                try {
                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null) {
                    final credential = EmailAuthProvider.credential(
                      email: emailController.text.trim(),
                      password: passwordController.text,
                    );
                    await user.reauthenticateWithCredential(credential);
                    Navigator.of(dialogContext).pop();
                    _deleteUserAccount(context);
                  }
                } on FirebaseAuthException catch (e) {
                  setState(() => isLoading = false);
                  String errorMessage = 'Invalid credentials';
                  if (e.code == 'wrong-password') {
                    errorMessage = 'Incorrect password';
                  } else if (e.code == 'invalid-email') {
                    errorMessage = 'Invalid email address';
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(errorMessage)),
                  );
                } catch (e) {
                  setState(() => isLoading = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Verification failed: ${e.toString()}')),
                  );
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Colors.white,
              ),
              child: isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Verify & Delete'),
            ),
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
        borderRadius: BorderRadius.circular(16.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(icon, size: 22.sp, color: iconColor),
              ),
              SizedBox(width: 16.w),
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
                    SizedBox(height: 2.h),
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
                size: 16.sp,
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
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(icon, size: 22.sp, color: iconColor),
          ),
          SizedBox(width: 16.w),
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
                SizedBox(height: 2.h),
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
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Divider(
        height: 1.h,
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
        width: 64.w,
        height: 64.h,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.primaryContainer,
            ],
          ),
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
              blurRadius: 20.r,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(
          Icons.account_balance_wallet,
          size: 32.sp,
          color: Colors.white,
        ),
      ),
      children: [
        SizedBox(height: 8.h),
        const Text(
          'A comprehensive transaction tracking application built with Flutter and Firebase.',
        ),
        SizedBox(height: 16.h),
        const Text(
          'Features:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 8.h),
        _buildFeatureItem('Track daily transactions'),
        _buildFeatureItem('Categorize spending'),
        _buildFeatureItem('View detailed analytics'),
        //_buildFeatureItem('Export data'),
        _buildFeatureItem('Dark/Light theme'),
        SizedBox(height: 16.h),
        Text(
          '© 2024 Transaction Tracker. All rights reserved.',
          style: TextStyle(
            fontSize: 12.sp,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4.h),
      child: Row(
        children: [
          Icon(Icons.check_circle, size: 16.sp, color: Colors.green),
          SizedBox(width: 8.w),
          Text(text),
        ],
      ),
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                Icons.logout,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            SizedBox(width: 12.h),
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
              context.go('/login');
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
            SizedBox(width: 12.w),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
      ),
    );
  }



  void _showWorkingFeedbackDialog(BuildContext context) {
    final feedbackController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: Colors.pink.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: const Icon(Icons.feedback, color: Colors.pink),
            ),
            SizedBox(width: 12.w),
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
                margin: EdgeInsets.only(top: 12.h),
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),

              // Header
              Padding(
                padding: EdgeInsets.all(24.w),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Icon(
                        Icons.monetization_on_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        size: 24.sp,
                      ),
                    ),
                    SizedBox(width: 16.w),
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
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  itemCount: state.availableCurrencies.length,
                  itemBuilder: (context, index) {
                    final currency = state.availableCurrencies[index];
                    final isSelected = currency.code == state.selectedCurrency.code;

                    return Container(
                      margin: EdgeInsets.only(bottom: 8.h),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primaryContainer
                            : Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
                        leading: Container(
                          width: 48.w,
                          height: 48.h,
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
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }
}