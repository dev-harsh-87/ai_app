import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../expenses/presentation/bloc/expense_bloc.dart';
import '../../../expenses/presentation/bloc/expense_state.dart';
import '../../../expenses/presentation/bloc/expense_event.dart';
import '../../../analytics/presentation/bloc/analytics_bloc.dart';
import '../../../analytics/presentation/bloc/analytics_state.dart';
import '../../../analytics/presentation/bloc/analytics_event.dart';
import '../../../expenses/data/models/expense_model.dart';
import '../../../../core/utils/formatters.dart';

class DashboardWidget extends StatefulWidget {
  final Function(int)? onTabChange;
  
  const DashboardWidget({super.key, this.onTabChange});

  @override
  State<DashboardWidget> createState() => _DashboardWidgetState();
}

class _DashboardWidgetState extends State<DashboardWidget> with AutomaticKeepAliveClientMixin {
  bool _hasLoadedData = false;
  bool _isInitialized = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ensure data is loaded when dependencies change (e.g., when BLoCs are available)
    if (!_isInitialized) {
      _initializeData();
    }
  }

  void _initializeData() {
    // Use multiple approaches to ensure data loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDashboardData();
    });
    
    // Also try immediate load in case post-frame callback doesn't work
    Future.microtask(() {
      if (mounted && !_hasLoadedData) {
        _loadDashboardData();
      }
    });
    
    _isInitialized = true;
  }

  void _loadDashboardData() {
    if (!mounted) return;

    try {
      // Check if BLoCs are available before using them
      final expenseBloc = context.read<ExpenseBloc>();
      final analyticsBloc = context.read<AnalyticsBloc>();
      
      // Trigger the ExpenseBloc load
      expenseBloc.add(const ExpenseLoadRequested());

      // Trigger the AnalyticsBloc load for the current month
      final now = DateTime.now();
      analyticsBloc.add(
        AnalyticsMonthlyRequested(year: now.year, month: now.month),
      );
      
      _hasLoadedData = true;
      debugPrint('Dashboard data loading triggered successfully');
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
      // Reset flag to allow retry
      _hasLoadedData = false;
      // Retry after a short delay
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !_hasLoadedData) {
          _loadDashboardData();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    return MultiBlocListener(
      listeners: [
        BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            // When user authenticates, reload dashboard data
            if (state is AuthAuthenticated) {
              debugPrint('User authenticated, loading dashboard data');
              _hasLoadedData = false;
              _loadDashboardData();
            }
          },
        ),
        BlocListener<ExpenseBloc, ExpenseState>(
          listener: (context, state) {
            // When expenses are loaded/updated, refresh analytics
            if (state is ExpenseLoaded || state is ExpenseStreamLoaded) {
              final now = DateTime.now();
              context.read<AnalyticsBloc>().add(
                AnalyticsMonthlyRequested(year: now.year, month: now.month),
              );
            }
          },
        ),
      ],
      child: RefreshIndicator(
        onRefresh: () async {
          // Allow refresh to fetch again
          _hasLoadedData = false;
          _loadDashboardData();
          // Wait a bit for the data to load
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroHeader(),
              const SizedBox(height: 20),
              _buildKpiRow(),
              const SizedBox(height: 20),
              _buildQuickActions(),
              const SizedBox(height: 20),
              _buildRecentExpenses(),
              const SizedBox(height: 20),
              _buildCategoryOverview(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroHeader() {
    final monthLabel = AppFormatters.monthYear(DateTime.now());
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        // If not authenticated, don't try to load data
        if (authState is! AuthAuthenticated) {
          return Container(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Please wait while we load your data...',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withOpacity(0.9),
                      ),
                ),
              ],
            ),
          );
        }
        
        final name = authState.user.name;
        return BlocBuilder<AnalyticsBloc, AnalyticsState>(
          builder: (context, anState) {
            final total = anState is AnalyticsMonthlyLoaded ? (anState.data['Total'] ?? 0.0) : 0.0;
            
            // Handle error state
            if (anState is AnalyticsError) {
              debugPrint('Analytics error: ${anState.message}');
            }
            
            // Handle initial state - trigger load if needed
            if (anState is AnalyticsInitial && !_hasLoadedData) {
              Future.microtask(() => _loadDashboardData());
            }

            return Container(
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
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 520;
                  final left = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hi, $name',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        monthLabel,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withOpacity(0.9),
                            ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'This Month',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70),
                      ),
                      Text(
                        AppFormatters.currencyINR(total),
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  );
                  // For now, only show the left side (CTA removed)
                  return left;
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildKpiRow() {
    return BlocBuilder<AnalyticsBloc, AnalyticsState>(
      builder: (context, aState) {
        final total = aState is AnalyticsMonthlyLoaded ? (aState.data['Total'] ?? 0.0) : 0.0;
        return BlocBuilder<ExpenseBloc, ExpenseState>(
          builder: (context, eState) {
            List<ExpenseModel> recent;
            if (eState is ExpenseStreamLoaded) {
              recent = List<ExpenseModel>.from(eState.expenses);
            } else if (eState is ExpenseLoaded) {
              recent = List<ExpenseModel>.from(eState.expenses);
            } else {
              recent = const <ExpenseModel>[];
            }
            // Sort by date desc and cap for KPI average calc (copy first to avoid unmodifiable list)
            final recentCopy = List<ExpenseModel>.of(recent);
            recentCopy.sort((a, b) => b.date.compareTo(a.date));
            final recentCount = recentCopy.length;
            final avg = recentCount > 0 ? (recentCopy.fold<double>(0, (s, e) => s + e.amount) / recentCount) : 0.0;

            return LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth;
                int columns;
                if (maxW >= 1000) {
                  columns = 3;
                } else if (maxW >= 650) {
                  columns = 3;
                } else if (maxW >= 430) {
                  columns = 2;
                } else {
                  columns = 1;
                }
                const gap = 12.0;
                final cardW = (maxW - gap * (columns - 1)) / columns;

                final tiles = <Widget>[
                  _kpiCard(
                    width: cardW,
                    label: 'This Month',
                    value: AppFormatters.currencyINR(total),
                    icon: Icons.payments_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  _kpiCard(
                    width: cardW,
                    label: 'Recent Items',
                    value: recentCount.toString(),
                    icon: Icons.receipt_long_outlined,
                    color: Colors.teal,
                  ),
                  _kpiCard(
                    width: cardW,
                    label: 'Avg (recent)',
                    value: recentCount > 0 ? AppFormatters.currencyINR(avg) : '-₹-',
                    icon: Icons.timeline_outlined,
                    color: Colors.orange,
                  ),
                ];

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: tiles,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildQuickActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final twoCols = maxW >= 480;
        final children = [
          _buildActionCard(
            icon: Icons.analytics,
            title: 'View Analytics',
            onTap: () {
              // Navigate to analytics tab (index 2) using callback
              if (widget.onTabChange != null) {
                widget.onTabChange!(2);
              } else {
                // Fallback to push navigation if callback not available
                context.push('/analytics');
              }
            },
          ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quick Actions', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            // Only one quick action for now (Analytics)
            Row(children: [Expanded(child: children[0])]),
          ],
        );
      },
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final color = Theme.of(context).colorScheme.primary;
    String subtitle = 'Quick access';
    if (title.toLowerCase().contains('add')) subtitle = 'Create a new entry';
    if (title.toLowerCase().contains('analytics')) subtitle = 'See insights';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.08)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentExpenses() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent Expenses', style: Theme.of(context).textTheme.titleLarge),
            TextButton(
                onPressed: () {
                  if (widget.onTabChange != null) {
                    widget.onTabChange!(1);
                  } else {
                    // Fallback to push navigation if callback not available
                    context.push('/expenses');
                  }
                },
                child: const Text('View All')),
          ],
        ),
        const SizedBox(height: 16),
        BlocBuilder<ExpenseBloc, ExpenseState>(
          builder: (context, state) {
            if (state is ExpenseLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            
            if (state is ExpenseError) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(Icons.error_outline, 
                           size: 48, 
                           color: Theme.of(context).colorScheme.error),
                      const SizedBox(height: 8),
                      Text('Failed to load expenses', 
                           style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(state.message, 
                           style: Theme.of(context).textTheme.bodySmall?.copyWith(
                             color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          _hasLoadedData = false;
                          _loadDashboardData();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }
            
            List<ExpenseModel> items = const [];
            if (state is ExpenseStreamLoaded) {
              items = List<ExpenseModel>.from(state.expenses);
            } else if (state is ExpenseLoaded) {
              items = List<ExpenseModel>.from(state.expenses);
            }
            if (items.isEmpty) return _buildEmptyState();
            final sorted = List<ExpenseModel>.of(items)..sort((a, b) => b.date.compareTo(a.date));
            items = sorted.take(4).toList();
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _buildExpenseItem(items[i]),
            );
          },
        ),
      ],
    );
  }

  Widget _buildExpenseItem(ExpenseModel expense) {
    return InkWell(
      onTap: () => _openExpenseDetail(expense.id),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(10),
              child: Text(ExpenseCategory.getIcon(expense.category), style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(expense.category, style: Theme.of(context).textTheme.bodySmall),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.calendar_today, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(AppFormatters.dateShort(expense.date), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(AppFormatters.currencyINR(expense.amount), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openExpenseDetail(String expenseId) async {
    final result = await context.push('/expense/$expenseId'); // wait until popped
    if (result == true && mounted) {
      _initializeData(); // reload list if something changed
    }
  }

  Widget _buildEmptyState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text('No expenses yet', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Start tracking your expenses by adding your first expense',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryOverview() {
    return BlocBuilder<AnalyticsBloc, AnalyticsState>(
      builder: (context, state) {
        if (state is AnalyticsLoading) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Category Breakdown', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ],
          );
        }
        
        if (state is AnalyticsError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Category Breakdown', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Failed to load category data',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }
        
        if (state is AnalyticsMonthlyLoaded) {
          final categories = Map<String, double>.from(state.data);
          categories.remove('Total');

          if (categories.isEmpty) {
            return const SizedBox.shrink();
          }

          final total = categories.values.fold<double>(0, (a, b) => a + b);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Category Breakdown', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = constraints.maxWidth;
                  int columns;
                  if (maxW >= 1000) {
                    columns = 3;
                  } else if (maxW >= 650) {
                    columns = 2;
                  } else {
                    columns = 1;
                  }
                  const gap = 12.0;
                  final cardW = (maxW - gap * (columns - 1)) / columns;
                  final items = categories.entries.map((e) => SizedBox(
                        width: cardW,
                        child: _buildCategoryItem(e.key, e.value, total),
                      ));
                  return Wrap(spacing: gap, runSpacing: gap, children: items.toList());
                },
              ),
            ],
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildCategoryItem(String category, double amount, double total) {
    final percentage = total > 0 ? (amount / total) * 100 : 0;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Text(ExpenseCategory.getIcon(category), style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(category, style: Theme.of(context).textTheme.titleMedium),
                    ),
                    Text(AppFormatters.currencyINR(amount), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
                  valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).colorScheme.primary),
                ),
                const SizedBox(height: 4),
                Text('${percentage.toStringAsFixed(1)}%', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiCard({required double width, required String label, required String value, required IconData icon, required Color color}) {
    return SizedBox(
      width: width,
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
                    child: Text(
                      value,
                      key: ValueKey(value),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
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
