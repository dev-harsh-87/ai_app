import 'dart:io';

import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../bloc/expense_bloc.dart';
import '../bloc/expense_state.dart';
import '../bloc/expense_event.dart';
import '../../data/models/expense_model.dart';
import '../../../../core/services/currency_service.dart';

class ExpenseDetailPage extends StatefulWidget {
  final String expenseId;
  const ExpenseDetailPage({super.key, required this.expenseId});

  @override
  State<ExpenseDetailPage> createState() => _ExpenseDetailPageState();
}

class _ExpenseDetailPageState extends State<ExpenseDetailPage> {

  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;
  bool _isLoadingAd = false;
  int _loadAttempts = 0;
  static const int _maxLoadAttempts = 3;

  @override
  void initState() {
    super.initState();
    context.read<ExpenseBloc>().add(ExpenseGetRequested(expenseId: widget.expenseId));
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _loadBannerAd();
      }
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

  void _safePop({bool reload = false}) {
    if (context.canPop()) {
      context.pop(true); // send back value
    } else {
      context.go('/expenses');
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _safePop();
        return false;
      },
      child: BlocConsumer<ExpenseBloc, ExpenseState>(
        listener: (context, state) {
          if (state is ExpenseOperationSuccess) {
            // After delete, go back
            _safePop();
          }
        },
        builder: (context, state) {
          if (state is ExpenseLoading) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (state is ExpenseError) {
            return Scaffold(
              appBar: AppBar(
                title: const Text('Transaction Details'),
                leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _safePop),
              ),
              body: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
                        const SizedBox(height: 12),
                        Text('Failed to load transaction', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(state.message, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: _safePop, child: const Text('Go Back')),
                      ],
                    ),
                  ),
                ),
              ),
              bottomNavigationBar: SafeArea(
                top: false,
                  child: _buildBannerWidget()),
            );
          }
          if (state is ExpenseDetailLoaded) {
            final e = state.expense;
            final dateStr = DateFormat('EEEE, MMM d, y • hh:mm a').format(e.date);
            final amountStr = CurrencyService.formatCurrency(context, e.amount);

            return Scaffold(
              appBar: AppBar(
                title: const Text('Transaction Details'),
                leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _safePop),
              ),
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Header card (replaces AppBar)

                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context).colorScheme.primary,
                              Theme.of(context).colorScheme.primary.withOpacity(0.85),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Leading image or emoji
                            if (e.imageUrl != null && e.imageUrl!.isNotEmpty)
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.white.withOpacity(0.35), width: 1),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4)),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Image.network(
                                  e.imageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: Colors.white.withOpacity(0.18),
                                    alignment: Alignment.center,
                                    child: Text(ExpenseCategory.getIcon(e.category), style: const TextStyle(fontSize: 28, color: Colors.white)),
                                  ),
                                ),
                              )
                            else
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: const EdgeInsets.all(14),
                                child: Text(ExpenseCategory.getIcon(e.category), style: const TextStyle(fontSize: 34, color: Colors.white)),
                              ),
                            const SizedBox(width: 16),
                            // Title and category chip
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      e.category,
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Amount on the right
                            Text(
                              amountStr,
                              textAlign: TextAlign.right,
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Content
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Info section (clean rows, responsive into two columns)
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final wide = constraints.maxWidth >= 700;
                              final rows = [
                                _infoRow(icon: Icons.calendar_today, label: 'Date', value: dateStr),
                                _infoRow(icon: Icons.category_outlined, label: 'Category', value: e.category),
                                _infoRow(icon: Icons.attach_money, label: 'Amount', value: amountStr),
                              ];
                              if (wide) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: _sectionContainer(children: [rows[0]])),
                                    const SizedBox(width: 12),
                                    Expanded(child: _sectionContainer(children: [rows[1], _divider(), rows[2]])),
                                  ],
                                );
                              }
                              return _sectionContainer(children: [
                                rows[0], _divider(), rows[1], _divider(), rows[2]
                              ]);
                            },
                          ),
                          const SizedBox(height: 12),

                          // Description section (no heavy card)
                          _sectionContainer(children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surfaceVariant,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(Icons.description_outlined, color: Theme.of(context).colorScheme.primary),
                                ),
                                const SizedBox(width: 10),
                                Text('Description', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (e.description.isNotEmpty)
                              SelectableText(e.description, style: Theme.of(context).textTheme.bodyMedium)
                            else
                              Text(
                                'No description added',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      fontStyle: FontStyle.italic,
                                    ),
                              ),
                          ]),
                          // const SizedBox(height: 100), // Extra space for bottom actions
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              bottomNavigationBar: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Action Section
                  _buildActionSection(e, amountStr, dateStr),
                  // Banner Ad
                  SafeArea(
                    top: false,
                    child: _buildBannerWidget(),
                  ),
                ],
              ),
            );
          }
          return const Scaffold();
        },
      ),
    );
  }

  Widget _buildBannerWidget() {
    if (_isBannerLoaded && _bannerAd != null) {
      return Container(
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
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

  Widget _sectionContainer({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _infoRow({required IconData icon, required String label, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _divider() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Divider(height: 1, color: Theme.of(context).dividerColor.withOpacity(0.3)),
      );

  Widget _buildActionSection(ExpenseModel expense, String amountStr, String dateStr) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Action Header

          
          // Primary Actions Row
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => context.push('/edit-expense/${expense.id}'),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final shareText = 'Transaction: ${expense.title}\nCategory: ${expense.category}\nAmount: $amountStr\nDate: $dateStr';
                    Share.share(shareText, subject: 'Transaction ${expense.title}');
                  },
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Secondary Actions Row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _safePop,
                  icon: const Icon(Icons.arrow_back_outlined),
                  label: const Text('Back'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showDeleteDialog(expense),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                    side: BorderSide(color: Theme.of(context).colorScheme.error),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(ExpenseModel expense) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(width: 8),
            const Text('Delete Transaction'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Are you sure you want to delete this transaction?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context).colorScheme.error.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    ExpenseCategory.getIcon(expense.category),
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.title,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          CurrencyService.formatCurrency(context, expense.amount),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This action cannot be undone.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.read<ExpenseBloc>().add(ExpenseDeleteRequested(expenseId: expense.id));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
