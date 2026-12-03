import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/seed.dart';
import '../../data/session_controller.dart';
import '../../shared/page.dart';
import '../../shared/ui.dart';

class CustomerVouchersScreen extends ConsumerStatefulWidget {
  const CustomerVouchersScreen({super.key});

  @override
  ConsumerState<CustomerVouchersScreen> createState() =>
      _CustomerVouchersScreenState();
}

class _CustomerVouchersScreenState
    extends ConsumerState<CustomerVouchersScreen> {
  String _filter = 'all';

  List<CustomerVoucher> get _vouchers =>
      vouchersFor(ref.watch(currentAccountProvider).customerId);

  List<CustomerVoucher> get _visible => _vouchers.where((voucher) {
    return switch (_filter) {
      'active' => voucher.status == VoucherStatus.active,
      'used' => voucher.status == VoucherStatus.used,
      'expired' => voucher.status == VoucherStatus.expired,
      _ => true,
    };
  }).toList();

  /// Number of offers behind each status chip.
  Map<String, int> _countsByStatus(List<CustomerVoucher> vouchers) {
    int countWhere(VoucherStatus status) =>
        vouchers.where((voucher) => voucher.status == status).length;
    return {
      'all': vouchers.length,
      'active': countWhere(VoucherStatus.active),
      'used': countWhere(VoucherStatus.used),
      'expired': countWhere(VoucherStatus.expired),
    };
  }

  @override
  Widget build(BuildContext context) {
    final vouchers = _vouchers;
    final visible = _visible;
    final filtered = _filter != 'all';

    return WashdayPage(
      bottomClearance: 112,
      onRefresh: WashdayRefresh.replay,
      children: [
        const WashdayPageHeading(
          kicker: 'Offers',
          title: 'Your vouchers',
          subtitle: 'Pick one offer for your next order.',
        ),
        WashdayCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          shadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WashdaySectionHead(
                kicker: 'Filter',
                title: 'Your offers',
                titleSize: 18,
                trailing: WashdayCountPill(
                  filtered
                      ? '${visible.length} of ${vouchers.length}'
                      : '${vouchers.length} vouchers',
                ),
              ),
              const SizedBox(height: 11),
              _VoucherStatusChipRow(
                filter: _filter,
                counts: _countsByStatus(vouchers),
                onSelected: (value) => setState(() => _filter = value),
              ),
            ],
          ),
        ),
        if (visible.isEmpty)
          _EmptyVouchers(filter: _filter)
        else
          for (final voucher in visible)
            if (voucher.status == VoucherStatus.active)
              _ActiveVoucherTicket(
                key: Key('voucher-ticket-${voucher.offer.code}'),
                offer: voucher.offer,
              )
            else
              _InactiveVoucherCard(
                key: Key('voucher-ticket-${voucher.offer.code}'),
                voucher: voucher,
              ),
      ],
    );
  }
}

class _VoucherStatusChipRow extends StatefulWidget {
  const _VoucherStatusChipRow({
    required this.filter,
    required this.counts,
    required this.onSelected,
  });

  final String filter;

  /// Number of offers behind each status, keyed by the status id.
  final Map<String, int> counts;

  final ValueChanged<String> onSelected;

  @override
  State<_VoucherStatusChipRow> createState() => _VoucherStatusChipRowState();
}

class _VoucherStatusChipRowState extends State<_VoucherStatusChipRow> {
  static const _statusOptions = [
    ('all', 'All'),
    ('active', 'Active'),
    ('used', 'Used'),
    ('expired', 'Expired'),
  ];

  @override
  Widget build(BuildContext context) {
    return WashdayStatusChipRow(
      scrollKey: const Key('vouchers-status-scroll'),
      leadingArrowKey: const Key('vouchers-status-left'),
      trailingArrowKey: const Key('vouchers-status-right'),
      leadingSemanticLabel: 'Scroll voucher filters left',
      trailingSemanticLabel: 'Scroll voucher filters right',
      items: [
        for (final option in _statusOptions)
          WashdayChipItem(
            key: ValueKey('voucher-chip-${option.$1}'),
            label: option.$2,
            selected: widget.filter == option.$1,
            count: widget.counts[option.$1],
            onTap: () => widget.onSelected(option.$1),
          ),
      ],
    );
  }
}

class _ActiveVoucherTicket extends StatelessWidget {
  const _ActiveVoucherTicket({super.key, required this.offer});

  final VoucherOffer offer;

  @override
  Widget build(BuildContext context) {
    final minimum = offer.minimumSpend.toStringAsFixed(2);
    final cap = offer.cap.toStringAsFixed(2);

    return WashdayCard(
      padding: EdgeInsets.zero,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 4, color: WashdayColors.amber500),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WashdayKicker(
                  'Active offer',
                  color: WashdayColors.amber700,
                ),
                const SizedBox(height: 10),
                Text(
                  offer.discountLabel,
                  style: WashdayType.style(
                    size: 28,
                    weight: 680,
                    color: WashdayColors.ink,
                    height: 1.05,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  offer.description,
                  style: WashdayType.muted(size: 13, height: 1.45),
                ),
              ],
            ),
          ),
          const _TicketSeam(),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 2, 18, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WashdayKicker('Your code'),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          offer.code,
                          maxLines: 1,
                          style: WashdayType.style(
                            size: 30,
                            weight: 690,
                            color: WashdayColors.ink,
                            letterSpacing: 2.4,
                            height: 1.05,
                            tabularFigures: true,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _CopyCodeButton(code: offer.code),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  offer.minimumSpend <= 0
                      ? 'No minimum spend · discount capped at $cap'
                      : 'Minimum spend $minimum · discount capped at $cap',
                  style: WashdayType.muted(size: 12, height: 1.45),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: const BoxDecoration(
              color: WashdayColors.surfaceMuted,
              border: Border(top: BorderSide(color: WashdayColors.hairline)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: WashdayColors.slate400,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Applied at weighing · one offer per order.',
                    style: WashdayType.muted(size: 11.5, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InactiveVoucherCard extends StatelessWidget {
  const _InactiveVoucherCard({super.key, required this.voucher});

  final CustomerVoucher voucher;

  @override
  Widget build(BuildContext context) {
    final offer = voucher.offer;
    final label = switch (voucher.status) {
      VoucherStatus.active => 'Active',
      VoucherStatus.used => 'Used',
      VoucherStatus.expired => 'Expired',
    };

    return WashdayCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      shadow: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: WashdayColors.surfaceMuted,
              borderRadius: BorderRadius.circular(WashdayRadii.tile),
              border: Border.all(color: WashdayColors.hairline),
            ),
            child: const Icon(
              Icons.local_offer_outlined,
              size: 18,
              color: WashdayColors.slate400,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        offer.code,
                        style: WashdayType.style(
                          size: 14,
                          weight: 680,
                          color: WashdayColors.textSecondary,
                          letterSpacing: 1.1,
                          height: 1.2,
                          tabularFigures: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    WashdayStatusPill(label, tone: WashdayTone.neutral),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${offer.discountLabel} · ${offer.description}',
                  style: WashdayType.muted(size: 11.5, height: 1.45),
                ),
                if (voucher.statusNote != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    voucher.statusNote!,
                    style: WashdayType.style(
                      size: 11,
                      weight: 620,
                      color: WashdayColors.slate500,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyVouchers extends StatelessWidget {
  const _EmptyVouchers({required this.filter});

  final String filter;

  @override
  Widget build(BuildContext context) {
    final (title, body) = switch (filter) {
      'used' => (
        'No used vouchers yet',
        'Vouchers you redeem at the counter appear here.',
      ),
      'expired' => (
        'No expired vouchers',
        'Offers move here once their end date passes.',
      ),
      'active' => (
        'No active vouchers',
        'New offers from the shop will appear here.',
      ),
      _ => (
        'No vouchers yet',
        'Offers from the shop will appear here as soon as they are added.',
      ),
    };

    return WashdayCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: WashdayType.title(size: 17)),
          const SizedBox(height: 5),
          Text(body, style: WashdayType.muted(size: 13, height: 1.5)),
        ],
      ),
    );
  }
}

class _CopyCodeButton extends StatefulWidget {
  const _CopyCodeButton({required this.code});

  final String code;

  @override
  State<_CopyCodeButton> createState() => _CopyCodeButtonState();
}

class _CopyCodeButtonState extends State<_CopyCodeButton> {
  Timer? _resetTimer;
  bool _copied = false;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    _resetTimer?.cancel();
    setState(() => _copied = true);
    _resetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      liveRegion: _copied,
      excludeSemantics: true,
      label: _copied
          ? 'Voucher code ${widget.code} copied'
          : 'Copy voucher code ${widget.code}',
      onTap: _copy,
      child: Material(
        color: WashdayColors.teal100,
        borderRadius: BorderRadius.circular(WashdayRadii.control),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _copy,
          child: Container(
            constraints: const BoxConstraints(minWidth: 84, minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(WashdayRadii.control),
              border: Border.all(color: WashdayColors.teal200),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 140),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: Row(
                key: ValueKey(_copied),
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _copied ? Icons.check_rounded : Icons.content_copy_rounded,
                    size: 15,
                    color: WashdayColors.teal700,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _copied ? 'Copied' : 'Copy',
                    style: const TextStyle(
                      fontFamily: WashdayType.family,
                      fontSize: 11.5,
                      height: 1.1,
                      color: WashdayColors.teal700,
                      fontVariations: [FontVariation('wght', 650)],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketSeam extends StatelessWidget {
  const _TicketSeam();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(child: CustomPaint(painter: _SeamPainter())),
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: WashdayColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: WashdayColors.hairlineStrong),
            ),
            child: const Icon(
              Icons.percent_rounded,
              size: 13,
              color: WashdayColors.amber700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeamPainter extends CustomPainter {
  const _SeamPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 16.0;
    final paint = Paint()
      ..color = WashdayColors.hairlineStrong
      ..strokeWidth = 1;
    const dash = 4.0;
    const gap = 4.0;
    final y = size.height / 2;
    for (double x = inset; x < size.width - inset; x += dash + gap) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dash, size.width - inset), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SeamPainter oldDelegate) => false;
}
