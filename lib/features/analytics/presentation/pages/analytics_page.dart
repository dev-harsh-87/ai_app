import 'dart:io';

import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import '../bloc/analytics_bloc.dart';
import '../bloc/analytics_state.dart';
import '../bloc/analytics_event.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  int _selectedPeriod = 0; // 0: Daily, 1: Weekly, 2: Monthly, 3: Yearly

  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;
  bool _isLoadingAd = false;
  int _loadAttempts = 0;
  static const int _maxLoadAttempts = 3;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    
    // Ensure we start with Daily period and clear any cached state
    _selectedPeriod = 0; // Daily is default
    debugPrint('Analytics Page: Initialized with Daily period selected');
    
    // Load Daily data after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('Analytics Page: Loading daily data on first frame');
      // Force reset to initial state and load daily data
      context.read<AnalyticsBloc>().add(AnalyticsDailyRequested(date: DateTime.now()));
    });

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _loadBannerAd();
      }
    });
  }

  void _loadAnalytics() {
    final now = DateTime.now();
    debugPrint('Analytics Page: Loading analytics for period $_selectedPeriod');
    switch (_selectedPeriod) {
      case 0:
        debugPrint('Analytics Page: Requesting daily data for $now');
        context.read<AnalyticsBloc>().add(AnalyticsDailyRequested(date: now));
        break;
      case 1:
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        context.read<AnalyticsBloc>().add(
          AnalyticsWeeklyRequested(startOfWeek: startOfWeek),
        );
        break;
      case 2:
        context.read<AnalyticsBloc>().add(
          AnalyticsMonthlyRequested(year: now.year, month: now.month),
        );
        break;
      case 3:
        context.read<AnalyticsBloc>().add(
          AnalyticsYearlyRequested(year: now.year),
        );
        break;
    }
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

  Widget _buildKpiRow(double total, Map<String, double> chartData) {
    String topCategory = '-';
    double topAmount = 0;
    if (chartData.isNotEmpty) {
      final entry = chartData.entries.reduce(
        (a, b) => a.value >= b.value ? a : b,
      );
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
        if (maxW >= 1000.w) {
          columns = 3;
        } else if (maxW >= 700.w) {
          columns = 3;
        } else if (maxW >= 480.w) {
          columns = 2;
        } else {
          columns = 1;
        }
        final gap = 12.w;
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

        return Wrap(spacing: gap, runSpacing: gap, children: cards);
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
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: Theme.of(context).dividerColor.withOpacity(0.1),
        ),
      ),
      padding: EdgeInsets.all(16.w),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, color: color, size: 28.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 18.sp,
                  ),
                ),
                if (subvalue != null) ...[
                  SizedBox(height: 2.h),
                  Text(
                    subvalue,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(fontSize: 12.sp),
                  ),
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
      spacing: 12.w,
      runSpacing: 8.h,
      children: chartData.entries.toList().asMap().entries.map((entry) {
        final idx = entry.key;
        final cat = entry.value.key;
        final amount = entry.value.value;
        final color = colorPalette[idx % colorPalette.length];
        final pct = total > 0 ? (amount / total) * 100 : 0;

        return Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(
              color: Theme.of(context).dividerColor.withOpacity(0.1),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10.w,
                height: 10.w,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              SizedBox(width: 8.w),
              Text(
                cat,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontSize: 14.sp),
              ),
              SizedBox(width: 8.w),
              Text(
                '${pct.toStringAsFixed(1)}%',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryCard(String category, double amount, double total) {
    final percentage = total > 0 ? (amount / total) * 100 : 0;

    return Card(
      margin: EdgeInsets.only(bottom: 8.h),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Center(
                child: Text(
                  _getCategoryIcon(category),
                  style: TextStyle(fontSize: 20.sp),
                ),
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontSize: 16.sp),
                  ),
                  SizedBox(height: 4.h),
                  LinearProgressIndicator(
                    value: percentage / 100,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Theme.of(context).colorScheme.primary,
                    ),
                    minHeight: 6.h,
                  ),
                ],
              ),
            ),
            SizedBox(width: 16.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${amount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 16.sp,
                  ),
                ),
                Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12.sp,
                  ),
                ),
              ],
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

  @override
  void dispose() {
    _tabController.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Period Selection
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: SegmentedButton<int>(
                      segments: [
                        ButtonSegment(
                          value: 0,
                          label: Text(
                            'Daily',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ButtonSegment(
                          value: 1,
                          label: Text(
                            'Weekly',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ButtonSegment(
                          value: 2,
                          label: Text(
                            'Monthly',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ButtonSegment(
                          value: 3,
                          label: Text(
                            'Yearly',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      selected: {_selectedPeriod},
                      onSelectionChanged: (Set<int> selection) {
                        setState(() {
                          _selectedPeriod = selection.first;
                        });
                        _loadAnalytics();
                      },
                      showSelectedIcon: false,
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
            //_buildBannerAdSection(),
          ],
        ),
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
    }
  }

  Widget _buildAnalyticsContent(AnalyticsState state) {
    Map<String, double> data = {};
    String title = '';
    String subtitle = '';

    // Check if the state matches the selected period, if not reload correct data
    bool stateMatchesPeriod = false;
    
    if (state is AnalyticsDailyLoaded && _selectedPeriod == 0) {
      data = state.data;
      title = 'Daily Expenses';
      subtitle = DateFormat('EEEE, MMMM d, y').format(state.date);
      stateMatchesPeriod = true;
    } else if (state is AnalyticsWeeklyLoaded && _selectedPeriod == 1) {
      data = state.data;
      title = 'Weekly Expenses';
      final endOfWeek = state.startOfWeek.add(const Duration(days: 6));
      subtitle =
          '${DateFormat('MMM d').format(state.startOfWeek)} - ${DateFormat('MMM d, y').format(endOfWeek)}';
      stateMatchesPeriod = true;
    } else if (state is AnalyticsMonthlyLoaded && _selectedPeriod == 2) {
      data = state.data;
      title = 'Monthly Expenses';
      subtitle = DateFormat('MMMM y').format(DateTime(state.year, state.month));
      stateMatchesPeriod = true;
    } else if (state is AnalyticsYearlyLoaded && _selectedPeriod == 3) {
      data = state.data;
      title = 'Yearly Expenses';
      subtitle = state.year.toString();
      stateMatchesPeriod = true;
    }
    
    // If state doesn't match selected period, reload the correct data
    if (!stateMatchesPeriod) {
      debugPrint('State mismatch detected. Selected: $_selectedPeriod, State: ${state.runtimeType}');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadAnalytics();
      });
      return const Center(child: CircularProgressIndicator());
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
                padding: EdgeInsets.all(20.w),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Responsive height based on width
                    final chartSize = constraints.maxWidth < 380.w
                        ? 220.h
                        : constraints.maxWidth < 700.w
                        ? 260.h
                        : 320.h;
                    return SizedBox(
                      height: chartSize,
                      child: PieChart(
                        PieChartData(
                          sections: _buildPieChartSections(
                            chartData,
                            total,
                            chartSize,
                          ),
                          centerSpaceRadius:
                              chartSize *
                              0.22, // 22% of height for center space
                          sectionsSpace: 2.w,
                          startDegreeOffset: -90,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            _buildLegend(chartData),
            const SizedBox(height: 24),
          ],

          // Category List
          Text('Categories', style: Theme.of(context).textTheme.titleLarge),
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
        final items = chartData.entries.map(
          (e) => SizedBox(
            width: cardW,
            child: _buildCategoryCard(e.key, e.value, total),
          ),
        );
        return Wrap(spacing: gap, runSpacing: gap, children: items.toList());
      },
    );
  }

  // Update _buildPieChartSections to accept chartSize for dynamic radius
  List<PieChartSectionData> _buildPieChartSections(
    Map<String, double> data,
    double total,
    double chartSize,
  ) {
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
        radius: chartSize * 0.25, // radius = 25% of chart height
        titleStyle: TextStyle(
          fontSize: (chartSize * 0.04).sp, // text size relative to chart
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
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
}
