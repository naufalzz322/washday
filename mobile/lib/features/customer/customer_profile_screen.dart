import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../data/orders_controller.dart';
import '../../data/session_controller.dart';
import '../../shared/page.dart';
import '../../shared/ui.dart';

class CustomerProfileScreen extends ConsumerWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(currentAccountProvider);
    final orders = ref.watch(ordersProvider).forCustomer(account.customerId);
    final collected = orders.where((order) => order.isCollected).length;
    final displayName = account.fullName.isEmpty
        ? account.name
        : account.fullName;

    return WashdayPage(
      bottomClearance: 112,
      onRefresh: WashdayRefresh.replay,
      children: [
        WashdayBackLink(
          label: 'Settings',
          onTap: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/customer/settings');
            }
          },
        ),
        const WashdayPageHeading(
          kicker: 'Account',
          title: 'Profile',
          subtitle: 'Your details and order history.',
        ),
        WashdayDeepCard(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: WashdayColors.white,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  account.initial,
                  style: WashdayType.style(
                    size: 22,
                    weight: 680,
                    color: WashdayColors.ink,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const WashdayKicker('Customer', color: Color(0xB3FFFFFF)),
                    const SizedBox(height: 6),
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WashdayType.title(size: 22, color: Colors.white),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      account.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WashdayType.muted(
                        size: 12,
                        color: const Color(0xCCFFFFFF),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        WashdayMetricStrip(
          metrics: [
            WashdayMetric(value: '${orders.length}', label: 'Orders'),
            WashdayMetric(value: '$collected', label: 'Collected'),
          ],
        ),
        WashdayCard(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 6),
          shadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Account details', style: WashdayType.title(size: 17)),
              const SizedBox(height: 6),
              WashdayDetailRow('Name', displayName),
              WashdayDetailRow('Email', account.email),
              WashdayDetailRow(
                'Phone',
                account.phone.isEmpty ? 'Optional · not added' : account.phone,
              ),
            ],
          ),
        ),
        WashdayButton(
          label: 'Edit profile',
          icon: Icons.edit_outlined,
          tone: WashdayButtonTone.secondary,
          onPressed: () => context.push('/customer/edit-profile'),
        ),
      ],
    );
  }
}
