import 'package:material_ui/material_ui.dart';

/// İLERİDE kullanılmak üzere soyut para kazanma altyapısı.
///
/// Şu anda HİÇBİR reklam SDK'sı ya da ödeme kütüphanesi projeye eklenmedi ve
/// aşağıdaki varsayılan uygulamalar her zaman "kullanılamaz" döner.
/// Etkinleştirmeden önce:
///  1. Google Play Families politikası ve "Teacher Approved"/Families reklam
///     ağı gereklilikleri doğrulanmalı,
///  2. satın alma ve reklam akışının önüne ebeveyn kapısı ([ParentalGate])
///     eklenip test edilmeli,
///  3. gizlilik politikası ve Veri güvenliği formu güncellenmeli,
///  4. [MonetizationPolicy.enabled] bilinçli olarak `true` yapılmalı.
abstract final class MonetizationPolicy {
  static const enabled = false;

  static bool canOffer({
    required bool familiesPolicyVerified,
    required bool parentalGateReady,
  }) => enabled && familiesPolicyVerified && parentalGateReady;
}

/// Ödüllü video ile bir oyunun kilidini açma.
abstract interface class RewardedVideoService {
  bool get isAvailable;
  Future<bool> showForUnlock(String gameId);
}

/// Gerçek parayla satın alma (ör. tüm dünyaların kilidi).
abstract interface class PurchaseService {
  bool get isAvailable;
  Future<bool> purchase(String productId);
}

/// Satın alma/reklamdan önce yetişkin doğrulaması.
abstract interface class ParentalGate {
  Future<bool> verify(BuildContext context);
}

class DisabledRewardedVideoService implements RewardedVideoService {
  const DisabledRewardedVideoService();

  @override
  bool get isAvailable => false;

  @override
  Future<bool> showForUnlock(String gameId) async => false;
}

class DisabledPurchaseService implements PurchaseService {
  const DisabledPurchaseService();

  @override
  bool get isAvailable => false;

  @override
  Future<bool> purchase(String productId) async => false;
}

class DisabledParentalGate implements ParentalGate {
  const DisabledParentalGate();

  @override
  Future<bool> verify(BuildContext context) async => false;
}
