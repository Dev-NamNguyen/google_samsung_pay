import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_samsung_pay/core/routes/route_names.dart';
import 'package:flutter/services.dart';

import 'package:google_samsung_pay/core/res/colors/colors.app.dart';
import 'package:google_samsung_pay/core/widgets/organisms/card_widgets.dart';
import 'package:google_samsung_pay/core/widgets/molecules/flow_widgets.dart';
import 'package:google_samsung_pay/features/card_registration/presentation/view_model/card.viewmodel.dart';
import 'package:provider/provider.dart';


// ------------------------------------------------------------------
// 02 — Thêm thẻ mới — Bước 2/4
// ------------------------------------------------------------------
class AddCardScreen extends StatefulWidget {
  const AddCardScreen({super.key});

  @override
  State<AddCardScreen> createState() => _AddCardScreenState();
}

class _AddCardScreenState extends State<AddCardScreen>
    with TickerProviderStateMixin {
  final _numberCtrl =
      TextEditingController(text: '4242 4242 4242 4242');
  final _nameCtrl = TextEditingController(text: 'SOPHIA');
  final _expiryCtrl = TextEditingController(text: '12/28');
  final _cvvCtrl = TextEditingController();

  // Hiệu ứng xòe thẻ kiểu clip "acre" (giống màn 05): 3 thẻ bắt đầu
  // chồng khít, nghiêng 3D, rồi tách ra theo chiều dọc với độ nảy lò xo
  // (easeOutBack). Thẻ mới đi trước, Visa rồi Mastercard theo sau.
  late final AnimationController _fanController;
  late final Animation<double> _newFan;
  late final Animation<double> _visaFan;
  late final Animation<double> _mcFan;

  // Giữ thẻ để xoay xem: kéo để nghiêng 3D, buông ra lò xo trở về mặt
  // gần nhất (trước hoặc sau, bội số của π). Kéo ngang quay quanh trục
  // Y không giới hạn — kéo ít thì nghiêng, kéo xa thì lật ra sau, kéo
  // tiếp thì xoay đủ 360° về lại mặt trước, bao nhiêu vòng cũng được.
  double _dragTiltX = 0.0;
  double _flipAngle = 0.0; // góc quay quanh trục Y, không giới hạn
  double _releaseTiltX = 0.0;
  double _releaseFromFlip = 0.0;
  double _releaseToFlip = 0.0;
  bool _holdingCard = false;
  late final AnimationController _releaseController;
  late final Animation<double> _releaseAnim;

  @override
  void initState() {
    super.initState();
    _fanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _newFan = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fanController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );
    _visaFan = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fanController,
        curve: const Interval(0.15, 0.85, curve: Curves.easeOutBack),
      ),
    );
    _mcFan = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fanController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOutBack),
      ),
    );
    _fanController.forward();

    // Animation buông tay: từ độ nghiêng lúc buông trở về 0 với độ nảy
    // lò xo (elasticOut: vượt nhẹ qua 0 rồi mới ổn định).
    _releaseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _releaseAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _releaseController, curve: Curves.elasticOut),
    );
  }

  void _onCardPanDown(DragDownDetails details) {
    setState(() {
      // Giữ lại đúng góc lúc chạm vào (kể cả khi đang nảy về), rồi dừng
      // animation trở về để tay cầm quyền điều khiển.
      final v = _releaseAnim.value;
      _flipAngle =
          _releaseFromFlip + (_releaseToFlip - _releaseFromFlip) * v;
      _dragTiltX = _releaseTiltX * (1 - v);
      _releaseController.stop();
      _releaseController.value = 0;
      _holdingCard = true;
    });
  }

  void _onCardPanUpdate(DragUpdateDetails details) {
    setState(() {
      // Kéo ngang quay thẻ quanh trục Y không giới hạn (kéo ít nghiêng,
      // kéo xa lật ra sau, kéo tiếp xoay đủ 360°); kéo dọc nghiêng lên
      // xuống, giới hạn ±0.6.
      _flipAngle += details.delta.dx * 0.005;
      _dragTiltX = (_dragTiltX - details.delta.dy * 0.005).clamp(-0.6, 0.6);
    });
  }

  void _releaseCard([double velocityX = 0]) {
    if (!_holdingCard) return;
    // Buông tay: nảy về mặt gần nhất — bội số của π gần nhất (0, ±π,
    // ±2π, ...). Vuốt nhanh (flick, |vận tốc| > 600px/s) thì lật luôn
    // sang mặt kia theo hướng vuốt, nhanh hơn (450ms thay vì 700ms).
    // Nghiêng dọc luôn về 0.
    _releaseFromFlip = _flipAngle;
    if (velocityX.abs() > 600) {
      final dir = velocityX > 0 ? 1 : -1;
      _releaseToFlip = ((_flipAngle / pi).round() + dir) * pi;
      _releaseController.duration = const Duration(milliseconds: 450);
    } else {
      _releaseToFlip = (_flipAngle / pi).round() * pi;
      _releaseController.duration = const Duration(milliseconds: 700);
    }
    _releaseTiltX = _dragTiltX;
    _holdingCard = false;
    _releaseController.forward(from: 0);
  }

  String get _displayHolder =>
      _nameCtrl.text.isEmpty ? 'SOPHIA' : _nameCtrl.text.toUpperCase();

  String get _displayCvv =>
      _cvvCtrl.text.isEmpty ? '•••' : _cvvCtrl.text;

  String get _displayNumber {
    final digits = _numberCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '•••• •••• •••• ••••';
    final grouped = <String>[];
    for (var i = 0; i < digits.length; i += 4) {
      grouped.add(digits.substring(
          i, i + 4 > digits.length ? digits.length : i + 4));
    }
    return grouped.join(' ');
  }

  bool get _valid =>
      _numberCtrl.text.replaceAll(RegExp(r'\D'), '').length >= 15 &&
      _nameCtrl.text.trim().isNotEmpty &&
      _expiryCtrl.text.length >= 5 &&
      _cvvCtrl.text.length >= 3;

  @override
  void dispose() {
    _fanController.dispose();
    _releaseController.dispose();
    _numberCtrl.dispose();
    _nameCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMastercard =
        _numberCtrl.text.replaceAll(RegExp(r'\D'), '').startsWith('5');
    return FlowScreen(
      screen: 2,
      step: 2,
      flowLabel: 'Đăng ký thẻ',
      title: '02 · Thêm thẻ mới',
      subtitle: 'Nhập thông tin thẻ của bạn. Thẻ preview cập nhật theo số gõ vào.',
      primaryLabel: 'Lưu thẻ',
      onPrimary: _valid
          ? () async {
              final vm = context.read<CardViewModel>();
              vm.updateForm(
                number: _numberCtrl.text,
                holder: _nameCtrl.text,
                expiry: _expiryCtrl.text,
                cvv: _cvvCtrl.text,
              );
              final ok = await vm.submitAddCard();
              if (!context.mounted) return;
              if (ok) {
                Navigator.of(context).pushNamed(RouteNames.otp);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(vm.errorMessage ?? 'Thêm thẻ thất bại')),
                );
              }
            }
          : null,
      primaryEnabled: _valid,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stack 3 thẻ xòe kiểu clip: thẻ mới đang gõ nằm trên cùng (live
          // preview), 2 thẻ đã lưu (Visa 4242, Mastercard 5588) mờ đi
          // nằm sau. Thẻ hẹp lại còn 300 (để có chỗ trượt ngang) rồi xòe
          // CHÉO như clip: Visa xuống-phải, Mastercard xuống-trái, mỗi
          // thẻ lệch ngang 36px + xuống 44px, xoay nhẹ như xòe bài.
          SizedBox(
            height: 200 + 2 * 44 + 8,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                _fanStackCard(
                  animation: _mcFan,
                  dx: -36,
                  dy: 88,
                  rz: -0.03,
                  child: const WhiteCard(
                    brand: 'mastercard',
                    last4: '5588',
                    cardNumber: '5588 •••• •••• 5588',
                    holder: 'SOPHIA',
                    expiry: '12/28',
                    width: 300,
                    dimmed: true,
                  ),
                ),
                _fanStackCard(
                  animation: _visaFan,
                  dx: 36,
                  dy: 44,
                  rz: 0.03,
                  child: const WhiteCard(
                    brand: 'visa',
                    last4: '4242',
                    cardNumber: '4242 •••• •••• 4242',
                    holder: 'SOPHIA',
                    expiry: '12/28',
                    width: 300,
                    dimmed: true,
                  ),
                ),
                _fanStackCard(
                  animation: _newFan,
                  dx: 0,
                  dy: 0,
                  rz: 0,
                  // Giữ thẻ mới để xoay xem: kéo nghiêng 3D theo tay, kéo
                  // đủ xa thì lật hẳn ra mặt sau; buông ra lò xo trở về
                  // mặt gần nhất (trước hoặc sau). Vuốt nhanh thì lật
                  // luôn sang mặt kia, không cần kéo hết quãng đường.
                  child: GestureDetector(
                    onPanDown: _onCardPanDown,
                    onPanUpdate: _onCardPanUpdate,
                    onPanEnd: (details) => _releaseCard(
                        details.velocity.pixelsPerSecond.dx),
                    onPanCancel: _releaseCard,
                    child: AnimatedBuilder(
                      animation: _releaseController,
                      builder: (context, child) {
                        final returning =
                            _releaseController.value > 0 && !_holdingCard;
                        final v = _releaseAnim.value;
                        final flip = returning
                            ? _releaseFromFlip +
                                (_releaseToFlip - _releaseFromFlip) * v
                            : _flipAngle;
                        final tiltX = returning
                            ? _releaseTiltX * (1 - v)
                            : _dragTiltX;
                        // Mặt trước hướng ra ngoài khi cos(góc) > 0
                        // (góc gần bội số chẵn của π); cos(góc) < 0 thì
                        // mặt sau hướng ra ngoài — đúng cho bao nhiêu
                        // vòng xoay cũng được.
                        final showFront = cos(flip) > 0;
                        return Transform(
                          key: const Key('hold-tilt'),
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0016)
                            ..rotateX(tiltX)
                            ..rotateY(flip)
                            ..scale(_holdingCard ? 1.03 : 1.0),
                          alignment: Alignment.center,
                          child: Stack(
                            children: [
                              Visibility(
                                visible: showFront,
                                child: child!,
                              ),
                              Visibility(
                                visible: !showFront,
                                // Mặt sau xoay sẵn 180° để khi thẻ lật
                                // qua thì đọc đúng chiều, không bị ngược.
                                child: Transform(
                                  transform: Matrix4.rotationY(pi),
                                  alignment: Alignment.center,
                                  child: WhiteCardBack(
                                    key: const Key('card-back'),
                                    holder: _displayHolder,
                                    cvv: _displayCvv,
                                    width: 300,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      child: WhiteCard(
                        brand: isMastercard ? 'mastercard' : 'visa',
                        last4: _numberCtrl.text
                                    .replaceAll(RegExp(r'\D'), '')
                                    .length >=
                                4
                            ? _numberCtrl.text
                                .replaceAll(RegExp(r'\D'), '')
                                .substring(_numberCtrl.text
                                        .replaceAll(RegExp(r'\D'), '')
                                        .length -
                                    4)
                            : '••••',
                        cardNumber: _displayNumber,
                        holder: _displayHolder,
                        expiry: _expiryCtrl.text.isEmpty
                            ? 'MM/YY'
                            : _expiryCtrl.text,
                        width: 300,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          const SectionLabel('SỐ THẺ'),
          const SizedBox(height: 8),
          TextField(
            controller: _numberCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(16),
              _CardNumberFormatter(),
            ],
            decoration: const InputDecoration(
                hintText: '4242 4242 4242 4242'),
            onChanged: (_) { setState(() {}); context.read<CardViewModel>().updateForm(number: _numberCtrl.text); },
          ),
          const SizedBox(height: AppSpacing.option),
          const SectionLabel('TÊN CHỦ THẺ'),
          const SizedBox(height: 8),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'SOPHIA'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.option),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('NGÀY HẾT HẠN'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _expiryCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                        _ExpiryFormatter(),
                      ],
                      decoration:
                          const InputDecoration(hintText: 'MM/YY'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.option),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('CVV'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _cvvCtrl,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: const InputDecoration(hintText: '•••'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
          const Row(
            children: [
              Icon(Icons.lock_outline, size: 16, color: AppColors.greyText),
              SizedBox(width: 6),
              // Chữ co lại (xuống 2 dòng nếu hẹp) thay vì tràn Row.
              Flexible(
                child: Text('Thông tin thẻ được mã hóa an toàn',
                    style:
                        TextStyle(fontSize: 13, color: AppColors.greyText)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Một thẻ trong stack xòe: lúc bắt đầu (t = 0) thẻ ở đúng vị trí thẻ
  // trên cùng (chồng khít), nghiêng 3D 0.45 rad, nhỏ lại 0.94 và mờ dần;
  // lúc xong (t = 1) trượt tới vị trí xòe (dx, dy) và xoay nhẹ (rz) như
  // xòe bài, còn nghiêng nhẹ 0.06 rad như clip. easeOutBack làm t vượt
  // nhẹ qua 1 nên thẻ nảy qua vị trí cuối một chút rồi mới ổn định —
  // kiểu lò xo giảm chấn.
  Widget _fanStackCard({
    required Animation<double> animation,
    required double dx,
    required double dy,
    required double rz,
    required Widget child,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        final away = 1 - t;
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0016)
          ..rotateX(away * 0.45 + 0.06)
          ..rotateZ(rz * t)
          ..scale(0.94 + 0.06 * t);
        return Transform.translate(
          offset: Offset(dx * t, dy * t),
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
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final grouped = <String>[];
    for (var i = 0; i < digits.length; i += 4) {
      grouped.add(digits.substring(
          i, i + 4 > digits.length ? digits.length : i + 4));
    }
    return TextEditingValue(
      text: grouped.join(' '),
      selection:
          TextSelection.collapsed(offset: grouped.join(' ').length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final text =
        digits.length > 2 ? '${digits.substring(0, 2)}/${digits.substring(2)}' : digits;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
