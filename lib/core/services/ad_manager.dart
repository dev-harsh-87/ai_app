import 'dart:io';
import 'dart:ui';

import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdManager {
  BannerAd? _bannerAd;
  bool _isLoading = false;
  bool _isDisposed = false;
  int _loadAttempts = 0;
  static const int _maxAttempts = 3;

  final Function(BannerAd) onAdLoaded;
  final VoidCallback? onAdFailedPermanently;

  AdManager({
    required this.onAdLoaded,
    this.onAdFailedPermanently,
  });

  bool get isLoaded => _bannerAd != null;
  BannerAd? get bannerAd => _bannerAd;

  void loadAd() {
    if (_isLoading || _isDisposed || _loadAttempts >= _maxAttempts) {
      return;
    }

    _isLoading = true;
    _loadAttempts++;

    debugPrint('🔄 Loading banner ad (Attempt $_loadAttempts/$_maxAttempts)');

    _bannerAd?.dispose();
    _bannerAd = null;

    _bannerAd = BannerAd(
      adUnitId: _getAdUnitId(),
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (_isDisposed) {
            ad.dispose();
            return;
          }
          debugPrint('✅ Banner ad loaded (Attempt $_loadAttempts)');
          _isLoading = false;
          onAdLoaded(ad as BannerAd);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('❌ Banner ad failed: ${error.message} (Code: ${error.code})');
          _isLoading = false;
          ad.dispose();

          if (!_isDisposed && _loadAttempts < _maxAttempts) {
            final delay = Duration(seconds: _loadAttempts * 30);
            Future.delayed(delay, () {
              if (!_isDisposed) loadAd();
            });
          } else {
            _bannerAd = null;
            onAdFailedPermanently?.call();
          }
        },
        onAdOpened: (ad) => debugPrint('📖 Banner ad opened'),
        onAdClosed: (ad) => debugPrint('📕 Banner ad closed'),
        onAdImpression: (ad) => debugPrint('👁️ Banner ad impression'),
        onPaidEvent: (ad, valueMicros, precision, currencyCode) {
          debugPrint('💰 Paid event: $valueMicros $currencyCode');
        },
      ),
    )..load();
  }

  String _getAdUnitId() {
    if (Platform.isAndroid) {
      return AppFormatters.androidBannerId;
    } else if (Platform.isIOS) {
      return AppFormatters.iosBannerId;
    }
    throw UnsupportedError('Unsupported platform');
  }

  void dispose() {
    _isDisposed = true;
    _bannerAd?.dispose();
    _bannerAd = null;
  }
}