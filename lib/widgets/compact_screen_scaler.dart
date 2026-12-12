import 'package:material_ui/material_ui.dart';

/// Oyun ekranları yatay tablet (≈1280×800 mantıksal piksel) için tasarlandı.
/// Telefon gibi kısa ekranlarda tüm uygulama [minHeight] yüksekliğinde sanal
/// bir alanda çizilir ve ekrana orantılı sığdırılır; böylece hiçbir oyun
/// nesnesi taşmaz ya da üst üste binmez. Navigator ve sürükle-bırak katmanı
/// da bu alanın içinde kaldığı için dokunma koordinatları doğru kalır.
class CompactScreenScaler extends StatelessWidget {
  const CompactScreenScaler({
    super.key,
    required this.child,
    this.minHeight = 640,
  });

  final Widget child;
  final double minHeight;

  /// Verilen gerçek ekran boyutu için çizimin yapılacağı sanal boyut.
  static Size virtualSize(Size real, {double minHeight = 640}) {
    if (real.isEmpty || real.height >= minHeight) return real;
    final k = minHeight / real.height;
    return Size(real.width * k, minHeight);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final real = media.size;
    final virtual = virtualSize(real, minHeight: minHeight);
    if (virtual == real) return child;
    final k = virtual.height / real.height;
    return ColoredBox(
      color: Colors.black,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox.fromSize(
          size: virtual,
          child: MediaQuery(
            data: media.copyWith(
              size: virtual,
              devicePixelRatio: media.devicePixelRatio / k,
              padding: media.padding * k,
              viewPadding: media.viewPadding * k,
              viewInsets: media.viewInsets * k,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
