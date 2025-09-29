import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../bloc/analytics_bloc.dart';
import '../bloc/analytics_state.dart';
import '../bloc/analytics_event.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> with TickerProviderStateMixin {
  late TabController _tabController;
  int _selectedPeriod = 0; // 0: Daily, 1: Weekly, 2: Monthly, 3: Yearly

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAnalytics();
  }

  Widget _buildKpiRow(double total, Map<String, double> chartData) {
    // Compute top category
    String topCategory = '-';
    double topAmount = 0;
    if (chartData.isNotEmpty) {
      final entry = chartData.entries.reduce((a, b) => a.value >= b.value ? a : b);
      topCategory = entry.key;
      topAmount = entry.value;
    }

    final totalFmt = '\$${total.toStringAsFixed(2)}';
    final topFmt = topAmount > 0 ? '\$${topAmount.toStringAsFixed(2)}' : '-';
    final categoriesCount = chartData.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        int columns;
        if (maxW >= 1000) {
          columns = 3;
        } else if (maxW >= 700) {
          columns = 3;
        } else if (maxW >= 480) {
          columns = 2;
        } else {
          columns = 1;
        }
        final gap = 12.0;
        final cardW = (maxW - gap * (columns - 1)) / columns;

        final cards = <Widget>[
          SizedBox(
            width: cardW,
            child: _kpiCard(
              label: 'Total Spent',
              value: totalFmt,
              icon: Icons.payments_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          SizedBox(
            width: cardW,
            child: _kpiCard(
              label: 'Top Category',
              value: topCategory,
              subvalue: topFmt,
              icon: Icons.leaderboard_outlined,
              color: Colors.orange,
            ),
          ),
          SizedBox(
            width: cardW,
            child: _kpiCard(
              label: 'Categories',
              value: categoriesCount.toString(),
              icon: Icons.category_outlined,
              color: Colors.teal,
            ),
          ),
        ];

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards,
        );
      },
    );
  }

  Widget _kpiCard({
    required String label,
    required String value,
    String? subvalue,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (subvalue != null) ...[
                  const SizedBox(height: 2),
                  Text(subvalue, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend(Map<String, double> chartData) {
    final total = chartData.values.fold<double>(0, (a, b) => a + b);
    final colorPalette = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
      Colors.amber,
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: chartData.entries.toList().asMap().entries.map((entry) {
        final idx = entry.key;
        final cat = entry.value.key;
        final amount = entry.value.value;
        final color = colorPalette[idx % colorPalette.length];
        final pct = total > 0 ? (amount / total) * 100 : 0;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(cat, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(width: 8),
              Text('${pct.toStringAsFixed(1)}%', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
        );
      }).toList(),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadAnalytics() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 0: // Daily
        context.read<AnalyticsBloc>().add(AnalyticsDailyRequested(date: now));
        break;
      case 1: // Weekly
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        context.read<AnalyticsBloc>().add(AnalyticsWeeklyRequested(startOfWeek: startOfWeek));
        break;
      case 2: // Monthly
        context.read<AnalyticsBloc>().add(AnalyticsMonthlyRequested(year: now.year, month: now.month));
        break;
      case 3: // Yearly
        context.read<AnalyticsBloc>().add(AnalyticsYearlyRequested(year: now.year));
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Period Selection
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Daily')),
                      ButtonSegment(value: 1, label: Text('Weekly')),
                      ButtonSegment(value: 2, label: Text('Monthly')),
                      ButtonSegment(value: 3, label: Text('Yearly')),
                    ],
                    selected: {_selectedPeriod},
                    onSelectionChanged: (Set<int> selection) {
                      setState(() {
                        _selectedPeriod = selection.first;
                      });
                      _loadAnalytics();
                    },
                  ),
                ),
              ],
            ),
          ),
          
          // Analytics Content
          Expanded(
            child: BlocBuilder<AnalyticsBloc, AnalyticsState>(
              builder: (context, state) {
                if (state is AnalyticsLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is AnalyticsError) {
                  return _buildErrorState(state.message);
                } else if (state is AnalyticsDailyLoaded ||
                           state is AnalyticsWeeklyLoaded ||
                           state is AnalyticsMonthlyLoaded ||
                           state is AnalyticsYearlyLoaded) {
                  return _buildAnalyticsContent(state);
                }
                return _buildEmptyState();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsContent(AnalyticsState state) {
    Map<String, double> data = {};
    String title = '';
    String subtitle = '';

    if (state is AnalyticsDailyLoaded) {
      data = state.data;
      title = 'Daily Expenses';
      subtitle = DateFormat('EEEE, MMMM d, y').format(state.date);
    } else if (state is AnalyticsWeeklyLoaded) {
      data = state.data;
      title = 'Weekly Expenses';
      final endOfWeek = state.startOfWeek.add(const Duration(days: 6));
      subtitle = '${DateFormat('MMM d').format(state.startOfWeek)} - ${DateFormat('MMM d, y').format(endOfWeek)}';
    } else if (state is AnalyticsMonthlyLoaded) {
      data = state.data;
      title = 'Monthly Expenses';
      subtitle = DateFormat('MMMM y').format(DateTime(state.year, state.month));
    } else if (state is AnalyticsYearlyLoaded) {
      data = state.data;
      title = 'Yearly Expenses';
      subtitle = state.year.toString();
    }

    final total = data['Total'] ?? 0;
    final chartData = Map<String, double>.from(data);
    chartData.remove('Total');

    if (chartData.isEmpty) {
      return _buildEmptyState();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildKpiRow(total, chartData),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Pie Chart
          if (chartData.isNotEmpty) ...[
            Text(
              'Expense Breakdown',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  height: () {
                    final w = MediaQuery.of(context).size.width;
                    if (w < 380) return 220.0;
                    if (w < 700) return 260.0;
                    return 320.0;
                  }(),
                  child: PieChart(
                    PieChartData(
                      sections: _buildPieChartSections(chartData, total),
                      centerSpaceRadius: 70,
                      sectionsSpace: 2,
                      startDegreeOffset: -90,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _buildLegend(chartData),
            const SizedBox(height: 24),
          ],

          // Category List
          Text(
            'Categories',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _buildCategoryGrid(chartData, total),
        ],
      ),
    );
  }

  Widget _buildCategoryGrid(Map<String, double> chartData, double total) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        int columns;
        if (maxW >= 1100) {
          columns = 3;
        } else if (maxW >= 700) {
          columns = 2;
        } else {
          columns = 1;
        }
        const gap = 12.0;
        final cardW = (maxW - gap * (columns - 1)) / columns;
        final items = chartData.entries.map((e) => SizedBox(
          width: cardW,
          child: _buildCategoryCard(e.key, e.value, total),
        ));
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: items.toList(),
        );
      },
    );
  }

  List<PieChartSectionData> _buildPieChartSections(Map<String, double> data, double total) {
    final colors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
      Colors.amber,
    ];

    return data.entries.map((entry) {
      final index = data.keys.toList().indexOf(entry.key);
      final percentage = total > 0 ? (entry.value / total) * 100 : 0;
      
      return PieChartSectionData(
        color: colors[index % colors.length],
        value: entry.value,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 80,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildCategoryCard(String category, double amount, double total) {
    final percentage = total > 0 ? (amount / total) * 100 : 0;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  _getCategoryIcon(category),
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: percentage / 100,
                    backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${amount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No data available',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Add some expenses to see your analytics',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading analytics',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadAnalytics,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  String _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return '🍔';
      case 'transportation':
        return '🚗';
      case 'shopping':
        return '🛒';
      case 'entertainment':
        return '🎬';
      case 'bills':
        return '💡';
      case 'healthcare':
        return '🏥';
      case 'education':
        return '📚';
      case 'travel':
        return '✈️';
      default:
        return '📝';
    }
  }
}
