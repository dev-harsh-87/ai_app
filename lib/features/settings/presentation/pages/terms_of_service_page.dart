import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Terms of Service',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Last updated: ${DateTime.now().year}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Content
              _buildSection(
                context,
                'Acceptance of Terms',
                'By downloading, installing, or using the Transaction Tracker application, you agree to be bound by these Terms of Service.',
              ),
              _buildSection(
                context,
                'Description of Service',
                'Transaction Tracker is a personal finance management application that helps you track your transactions, manage budgets, and analyze your spending patterns.',
              ),
              _buildSection(
                context,
                'User Accounts',
                'You may create an account to access additional features. You are responsible for maintaining the confidentiality of your account credentials.',
              ),
              _buildSection(
                context,
                'Acceptable Use',
                'You agree to use the service only for lawful purposes and in accordance with these terms. You will not use the service to engage in any illegal activities.',
              ),
              _buildSection(
                context,
                'Data and Privacy',
                'Your privacy is important to us. Please review our Privacy Policy to understand how we collect, use, and protect your information.',
              ),
              _buildSection(
                context,
                'Intellectual Property',
                'The service and its original content, features, and functionality are owned by us and are protected by international copyright, trademark, and other intellectual property laws.',
              ),
              _buildSection(
                context,
                'Disclaimers',
                'The service is provided "as is" without warranties of any kind. We do not guarantee that the service will be error-free or uninterrupted.',
              ),
              _buildSection(
                context,
                'Limitation of Liability',
                'In no event shall we be liable for any indirect, incidental, special, consequential, or punitive damages arising out of your use of the service.',
              ),
              _buildSection(
                context,
                'Termination',
                'We may terminate or suspend your account and access to the service immediately, without prior notice, for conduct that we believe violates these terms.',
              ),
              _buildSection(
                context,
                'Changes to Terms',
                'We reserve the right to modify these terms at any time. We will notify users of any material changes through the application.',
              ),
              _buildSection(
                context,
                'Governing Law',
                'These terms shall be governed by and construed in accordance with the laws of the jurisdiction in which our company is located.',
              ),
              _buildSection(
                context,
                'Contact Information',
                'If you have any questions about these Terms of Service, please contact us through the app\'s support channels.',
              ),

              const SizedBox(height: 32),
              // Footer
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.gavel_outlined,
                      size: 24,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Legal Agreement',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'These terms constitute a legally binding agreement between you and Transaction Tracker. Please read them carefully.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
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

  Widget _buildSection(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              height: 1.5,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
