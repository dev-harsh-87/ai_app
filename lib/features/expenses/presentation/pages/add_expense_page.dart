import 'dart:io';

import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import '../bloc/expense_bloc.dart';
import '../bloc/expense_state.dart';
import '../bloc/expense_event.dart';
import '../../data/models/expense_model.dart';
import '../../../../core/services/currency_service.dart';

class AddExpensePage extends StatefulWidget {
  const AddExpensePage({super.key});

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  
  String _selectedCategory = ExpenseCategory.categories.first;
  String _selectedTransactionType = TransactionType.debit;
  DateTime _selectedDate = DateTime.now();

  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;
  bool _isLoadingAd = false;
  int _loadAttempts = 0;
  static const int _maxLoadAttempts = 3;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 500), () {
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

  void _safePop() {
    // Use GoRouter's pop if possible, otherwise go to a safe fallback route
    if (context.canPop()) {
      debugPrint('CANPOP');
      context.pop();
    } else {
      debugPrint('POPTOHOME');
      context.go('/home');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  void _onSavePressed() {
    if (_formKey.currentState?.validate() ?? false) {
      final displayAmount = double.parse(_amountController.text);
      // Convert from display currency to base currency for storage
      final baseAmount = CurrencyService.convertToBase(context, displayAmount);
      
      final expense = ExpenseModel(
        id: '',
        userId: '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        amount: baseAmount, // Store in base currency (USD)
        category: _selectedCategory,
        transactionType: _selectedTransactionType,
        date: _selectedDate,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      context.read<ExpenseBloc>().add(ExpenseAddRequested(expense: expense));
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // allow body to extend behind bottom bar
      extendBodyBehindAppBar: true, // extend behind status bar
      appBar: AppBar(
        title: Text('Add Transaction', style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w600)),
        leading: IconButton(
          icon: Icon(Icons.close, size: 22.sp,),
          onPressed: _safePop,
        ),
        actions: [
          BlocConsumer<ExpenseBloc, ExpenseState>(
            listener: (context, state) {
              if (state is ExpenseOperationSuccess) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: Colors.green,
                  ),
                );
                _safePop();
              } else if (state is ExpenseError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: Theme.of(context).colorScheme.error,
                  ),
                );
              }
            },
            builder: (context, state) {
              return Padding(
                padding: EdgeInsets.only(right: 12.w),
                child: TextButton(
                  onPressed: state is ExpenseLoading ? null : _onSavePressed,
                  child: state is ExpenseLoading
                      ? SizedBox(
                    width: 16.w,
                    height: 16.w,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  )
                      : Text(
                    'Save',
                    style: TextStyle(fontSize: 14.sp),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.all(16.w),
                    child: Column(
                      children: [
                        // Amount Field
                        Card(
                          child: Padding(
                            padding: EdgeInsets.all(16.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Amount',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                SizedBox(height: 8.h),
                                TextFormField(
                                  controller: _amountController,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                  decoration: InputDecoration(
                                    prefixText: '${CurrencyService.getCurrentCurrency(context).symbol} ',
                                    prefixStyle: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    hintText: '0.00',
                                    border: InputBorder.none,
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter an amount';
                                    }
                                    final amount = double.tryParse(value);
                                    if (amount == null || amount <= 0) {
                                      return 'Please enter a valid amount';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 16.h),

                        // Title Field
                        TextFormField(
                          controller: _titleController,
                          decoration: InputDecoration(
                            labelText: 'Title',
                            prefixIcon: Icon(Icons.title, size: 20.sp,),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a title';
                            }
                            return null;
                          },
                        ),
                        SizedBox(height: 16.h),

                        // Description Field
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Description (Optional)',
                            prefixIcon: Icon(Icons.description, size: 20.sp,),
                            alignLabelWithHint: true,
                          ),
                        ),
                        SizedBox(height: 16.h),

                        // Transaction Type Selection
                        Card(
                          child: Padding(
                            padding: EdgeInsets.all(16.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Transaction Type',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                SizedBox(height: 16.h),
                                Row(
                                  children: TransactionType.types.map((type) {
                                    final isSelected = type == _selectedTransactionType;
                                    return Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          right: type == TransactionType.debit ? 8.w : 0,
                                        ),
                                        child: FilterChip(
                                          label: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                type == TransactionType.debit
                                                    ? Icons.remove_circle_outline
                                                    : Icons.add_circle_outline,
                                                size: 18.sp,
                                                color: isSelected
                                                    ? (type == TransactionType.debit
                                                        ? Colors.red
                                                        : Colors.green)
                                                    : null,
                                              ),
                                              SizedBox(width: 4.w),
                                              Text(type),
                                            ],
                                          ),
                                          selected: isSelected,
                                          selectedColor: type == TransactionType.debit
                                              ? Colors.red.withOpacity(0.2)
                                              : Colors.green.withOpacity(0.2),
                                          onSelected: (selected) {
                                            if (selected) {
                                              setState(() {
                                                _selectedTransactionType = type;
                                              });
                                            }
                                          },
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 16.h),

                        // Category Selection
                        Card(
                          child: Padding(
                            padding: EdgeInsets.all(16.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Category',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                SizedBox(height: 16.h),
                                Wrap(
                                  spacing: 8.w,
                                  runSpacing: 8.h,
                                  children: ExpenseCategory.categories.map((category) {
                                    final isSelected = category == _selectedCategory;
                                    return FilterChip(
                                      label: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(ExpenseCategory.getIcon(category)),
                                          SizedBox(width: 4.w),
                                          Text(category),
                                        ],
                                      ),
                                      selected: isSelected,
                                      onSelected: (selected) {
                                        if (selected) {
                                          setState(() {
                                            _selectedCategory = category;
                                          });
                                        }
                                      },
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 16.h),

                        // Date Selection
                        Card(
                          child: ListTile(
                            leading: Icon(Icons.calendar_today, size: 20.sp,),
                            title: Text('Date', style: TextStyle(fontSize: 15.sp),),
                            subtitle: Text(DateFormat('EEEE, MMMM d, y').format(_selectedDate)),
                            trailing: Icon(Icons.arrow_forward_ios, size: 16.sp,),
                            onTap: _selectDate,
                          ),
                        ),
                        SizedBox(height: 32.h),

                        // Save Button
                        BlocBuilder<ExpenseBloc, ExpenseState>(
                          builder: (context, state) {
                            return SizedBox(
                              width: double.infinity,
                              height: 48.w,
                              child: ElevatedButton(
                                onPressed: state is ExpenseLoading ? null : _onSavePressed,
                                child: state is ExpenseLoading
                                    ? Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            width: 20.w,
                                            height: 20.w,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          ),
                                          SizedBox(width: 10.w),
                                          Text('Saving...', style: TextStyle(fontSize: 14.sp)),
                                        ],
                                      )
                                    : Text('Save Transaction', style: TextStyle(fontSize: 15.sp)),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _buildBannerAdSection()
            ],
          ),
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
      //   padding: EdgeInsets.all(16.w),
      //   child: Text(
      //     'Ads unavailable',
      //     style: TextStyle(color: Colors.grey[400], fontSize: 12),
      //   ),
      // );
    }
  }
}
