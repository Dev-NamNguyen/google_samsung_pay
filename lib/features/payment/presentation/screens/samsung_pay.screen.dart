import 'package:flutter/material.dart';
import 'package:google_samsung_pay/core/routes/route_names.dart';

import 'package:google_samsung_pay/core/res/colors/colors.app.dart';
import 'package:google_samsung_pay/core/widgets/organisms/card_widgets.dart';
import 'package:google_samsung_pay/core/widgets/molecules/flow_widgets.dart';
import 'package:google_samsung_pay/core/utils/payment.utils.dart';
import 'package:google_samsung_pay/features/payment/presentation/view_model/payment.viewmodel.dart';
import 'package:provider/provider.dart';


// ------------------------------------------------------------------
// 05 — Thanh toán Samsung Pay — Bước 1/4 (flow 2)
// ------------------------------------------------------------------
class SamsungPayScreen extends StatefulWidget {
  const SamsungPayScreen({super.key});

  @override
  State<SamsungPayScreen> createState() => _SamsungPayScreenState();
}

class _SamsungPayScreenState extends State<SamsungPayScreen>
    with SingleTickerProviderStateMixin {
  // Hiệu ứng xòe thẻ kiểu đầu clip "acre" mà William gửi: 2 thẻ bắt đầu
  // chồng khít, nghiêng 3D, rồi tách ra theo chiều dọc với độ nảy lò xo
  // (easeOutBack: vượt nhẹ qua vị trí cuối rồi mới ổn định). Visa đi trước,
  // Mastercard theo sau 150ms.
  late final AnimationController _fanController;
  late final Animation<double> _visaFan;
  late final Animation<double> _mcFan;

  @override
  void initState() {
    super.initState();
    _fanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _visaFan = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fanController,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutBack),
      ),
    );
    _mcFan = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fanController,
        curve: const Interval(0.15, 0.9, curve: Curves.easeOutBack),
      ),
    );
    _fanController.forward();
  }

  @override
  void dispose() {
    _fanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PaymentViewModel>();
    final selected = vm.selectedCardLast4 == '4242' ? 'visa' : 'mastercard';
    return FlowScreen(
      screen: 5,
      step: 1,
      flowLabel: 'Samsung Pay',
      pillLabel: 'SAMSUNG PAY • 1/4',
      title: '05 · Thanh toán Samsung Pay',
      subtitle: 'Chọn thẻ trong ví Samsung Pay để thanh toán.',
      primaryLabel: 'Thanh toán 50.000đ',
      onPrimary: () => Navigator.of(context).pushNamed(RouteNames.samsungPayAuth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ví Samsung Pay navy trên nền trắng, viền gradient ngược.
          Container(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            decoration: BoxDecoration(
              color: AppColors.samsungNavy,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.blueNeon, width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.samsungNavy.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Flexible để không tràn trên máy hẹp: chữ co lại
                    // (ellipsis) thay vì đẩy pill ra ngoài.
                    const Flexible(
                      child: Text(
                        'SAMSUNG Pay',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text('Ví của bạn',
                          style: TextStyle(
                              color: Colors.white, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('2 thẻ đã liên kết',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          const SectionLabel('CHỌN THẺ'),
          const SizedBox(height: AppSpacing.option),
          _fanCard(
            animation: _visaFan,
            direction: 1, // thẻ trên trượt xuống, chồng vào giữa
            child: _cardOption(
              brand: 'visa',
              label: 'Visa •• 4242 (mặc định)',
              sub: 'Mặc định',
              selected: selected == 'visa',
              onTap: () => vm.selectCard('4242'),
            ),
          ),
          const SizedBox(height: AppSpacing.option),
          _fanCard(
            animation: _mcFan,
            direction: -1, // thẻ dưới trượt lên, chồng vào giữa
            child: _cardOption(
              brand: 'mastercard',
              label: 'Mastercard •• 5588',
              sub: 'Thẻ phụ',
              selected: selected == 'mastercard',
              onTap: () => vm.selectCard('5588'),
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          Container(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            decoration: BoxDecoration(
              color: AppColors.backgroundAlt,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Nhãn co lại (xuống 2 dòng nếu hẹp) thay vì tràn,
                // số tiền bên phải giữ nguyên.
                Flexible(
                  child: Text('Số tiền thanh toán',
                      style: TextStyle(color: AppColors.greyText)),
                ),
                Text(formatVnd(vm.order.payable),
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Một thẻ trong hiệu ứng xòe: lúc bắt đầu (t = 0) thẻ trượt về phía thẻ
  // còn lại 35% chiều cao, nghiêng 3D 0.45 rad (cạnh trên xa hơn, như clip),
  // nhỏ lại 0.94 và mờ dần; lúc xong (t = 1) về đúng vị trí, hết nghiêng.
  // easeOutBack làm t vượt nhẹ qua 1 nên thẻ nảy qua vị trí cuối một chút
  // rồi mới ổn định — đúng kiểu lò xo giảm chấn trong clip.
  Widget _fanCard({
    required Animation<double> animation,
    required double direction,
    required Widget child,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        final away = 1 - t;
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0016)
          ..rotateX(away * 0.45)
          ..scale(0.94 + 0.06 * t);
        return FractionalTranslation(
          translation: Offset(0, away * 0.35 * direction),
          child: Transform(
            transform: matrix,
            alignment: Alignment.center,
            child: Opacity(
              opacity: (t / 0.4).clamp(0.0, 1.0),
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }

  Widget _cardOption({
    required String brand,
    required String label,
    required String sub,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: BoxDecoration(
          color: AppColors.backgroundAlt,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.blueNeon : AppColors.greyLight,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            brand == 'visa'
                ? const VisaLogo(color: Color(0xFF1A1F71), fontSize: 18)
                : const MastercardLogo(size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  Text(sub,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.greyText)),
                ],
              ),
            ),
            if (selected && label.contains('4242'))
              const PalePill('Mặc định'),
            const SizedBox(width: 8),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColors.blueNeon : AppColors.greyText,
            ),
          ],
        ),
      ),
    );
  }
}
