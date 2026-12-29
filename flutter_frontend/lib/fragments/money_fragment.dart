import 'dart:convert';
import 'package:flutter/material.dart';

import '../api_client.dart';
import '../models/profile_response.dart';
import '../models/transaction.dart';
import '../models/transaction_history_response.dart';
import '../models/wallet_response.dart';
import '../screens/send_money_screen.dart';
import '../screens/transaction_details_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class MoneyFragment extends StatefulWidget {
  const MoneyFragment({super.key});

  @override
  State<MoneyFragment> createState() => _MoneyFragmentState();
}

class _MoneyFragmentState extends State<MoneyFragment> {
  List<Transaction> transactions = [];
  int balance = 0;
  String myUpiId = '';
  bool isLoading = true;
  bool hasError = false;

  @override
  void initState() {
    super.initState();
    fetchProfileAndHistory();
    fetchWalletBalance();
  }

  Future<void> fetchProfileAndHistory() async {
    try {
      final profileResponse = await ApiClient.get('/profile');
      if (!mounted) return;

      if (profileResponse.statusCode == 200) {
        ProfileResponse profile =
            ProfileResponse.fromJson(jsonDecode(profileResponse.body));
        myUpiId = profile.upiId;
        await fetchTransactionHistory();
      } else {
        setState(() {
          isLoading = false;
          hasError = true;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  Future<void> fetchTransactionHistory() async {
    try {
      final response = await ApiClient.get('/transactions/history');
      if (!mounted) return;

      if (response.statusCode == 200) {
        TransactionHistoryResponse history =
            TransactionHistoryResponse.fromJson(jsonDecode(response.body));

        setState(() {
          transactions = history.transactions;
          isLoading = false;
          hasError = false;
        });
      } else {
        setState(() {
          isLoading = false;
          hasError = true;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  Future<void> fetchWalletBalance() async {
    try {
      final response = await ApiClient.get('/wallet/balance');
      if (!mounted) return;

      if (response.statusCode == 200) {
        WalletResponse wallet =
            WalletResponse.fromJson(jsonDecode(response.body));

        setState(() {
          balance = wallet.balance;
        });
      }
    } catch (_) {
      // Ignore silent balance refresh error
    }
  }

  AppBadgeTone _toneForStatus(String status) {
    return switch (status.toUpperCase()) {
      'SUCCESS' || 'APPROVED' => AppBadgeTone.success,
      'PENDING' || 'FLAGGED' => AppBadgeTone.warning,
      _ => AppBadgeTone.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final statusColors = context.statusColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Money'),
        actions: [
          IconButton(
            tooltip: 'Refresh balance',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              fetchWalletBalance();
              fetchProfileAndHistory();
            },
          ),
        ],
      ),
      body: AnimatedGradientBackground(
        strong: false,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.xs),
                AppStaggeredEntrance(
                  delayMs: 0,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      gradient: AppFintechColors.heroGradient,
                      borderRadius: AppRadius.card,
                      boxShadow: AppFintechColors.softShadow(context),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Account Balance',
                          style: textTheme.labelMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '₹ $balance',
                          style: textTheme.displaySmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const AppSectionHeader(title: 'Recent Transactions'),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : hasError
                          ? AppStateView(
                              icon: Icons.cloud_off_rounded,
                              title: 'Could not load transactions',
                              subtitle: 'Check your connection and try again.',
                              actionLabel: 'Retry',
                              isError: true,
                              onAction: () {
                                setState(() {
                                  isLoading = true;
                                  hasError = false;
                                });
                                fetchProfileAndHistory();
                                fetchWalletBalance();
                              },
                            )
                          : transactions.isEmpty
                              ? buildEmptyState()
                              : ListView.separated(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  itemCount: transactions.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: AppSpacing.xs),
                                  itemBuilder: (context, index) {
                                    Transaction txn = transactions[index];
                                    final isIncoming = txn.toUpi == myUpiId;
                                    final isFailed = txn.status != 'SUCCESS' &&
                                        txn.status != 'PENDING';

                                    Color amountColor = colorScheme.onSurface;
                                    String displayUpi = txn.toUpi;
                                    String amountPrefix = '-';

                                    if (isFailed) {
                                      amountColor = colorScheme.error;
                                      amountPrefix = '';
                                    } else if (isIncoming) {
                                      amountColor = statusColors.success;
                                      displayUpi = txn.fromUpi;
                                      amountPrefix = '+';
                                    }

                                    return AppCard(
                                      padding: EdgeInsets.zero,
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          appPageRoute(
                                            TransactionDetailsScreen(
                                              status: txn.status,
                                              sender: txn.fromUpi,
                                              receiver: txn.toUpi,
                                              amount: txn.amount.toString(),
                                              message: '',
                                              riskScore: '',
                                              reason: '',
                                            ),
                                          ),
                                        );
                                      },
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: isIncoming
                                              ? statusColors.successContainer
                                              : colorScheme.surfaceContainerLow,
                                          child: Icon(
                                            isIncoming
                                                ? Icons.arrow_downward_rounded
                                                : Icons.arrow_upward_rounded,
                                            size: 20,
                                            color: isIncoming
                                                ? statusColors
                                                    .onSuccessContainer
                                                : colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                        title: Text(
                                          displayUpi,
                                          style: textTheme.titleMedium,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        subtitle: Padding(
                                          padding: const EdgeInsets.only(
                                            top: AppSpacing.xxs,
                                          ),
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: AppStatusBadge(
                                              label: txn.status,
                                              tone: _toneForStatus(txn.status),
                                            ),
                                          ),
                                        ),
                                        trailing: Text(
                                          '$amountPrefix₹ ${txn.amount}',
                                          style: textTheme.titleMedium?.copyWith(
                                            color: amountColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildEmptyState() {
    return AppStateView(
      icon: Icons.receipt_long_rounded,
      title: 'No transactions yet',
      subtitle: 'Your completed and pending UPI transfers will appear here.',
      actionLabel: 'Send Money',
      onAction: () {
        Navigator.push(
          context,
          appPageRoute(const SendMoneyScreen()),
        );
      },
    );
  }
}
