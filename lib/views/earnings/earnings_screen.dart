import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_logger.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/creator_profile.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/earnings_view_model.dart';
import '../../widgets/app_background.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/section_header.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/motion.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_widgets.dart';

/// What the creator has earned and been paid, and where payouts go.
class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  late final _viewModel = EarningsViewModel(AppScope.of(context).creator)..load();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _editAccount() async {
    final saved = await showFormSheet(
      context,
      title: 'Payout account',
      message: 'Payouts for completed orders go to this bank account.',
      submitLabel: 'Save account',
      fields: [
        FormFieldSpec(
          key: 'holder',
          label: 'Account holder name',
          validator: Validators.name,
          capitalization: TextCapitalization.words,
          initial: _viewModel.account?.holderName,
        ),
        FormFieldSpec(
          key: 'account',
          label: 'Account number',
          validator: Validators.account,
          keyboardType: TextInputType.number,
          formatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 18,
        ),
        FormFieldSpec(
          key: 'ifsc',
          label: 'IFSC',
          hint: 'HDFC0001234',
          validator: Validators.ifsc,
          capitalization: TextCapitalization.characters,
          maxLength: 11,
          initial: _viewModel.account?.ifsc,
        ),
      ],
      onSubmit: (values) => _viewModel.saveAccount(
        holderName: values['holder']!.trim(),
        accountNumber: values['account']!.trim(),
        ifsc: values['ifsc']!.trim().toUpperCase(),
      ),
    );
    if (saved && mounted) context.showMessage('Payout account saved.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: AppBar(title: const Text('Earnings')),
    body: AppBackground(
      child: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: ListenableBuilder(
            listenable: _viewModel,
            builder: (context, _) => ContentSwitcher(
              loading: _viewModel.status == LoadStatus.loading,
              skeleton: const SkeletonPage(
                children: [
                  BoneStatsCard(),
                  SizedBox(height: 22),
                  Bone(share: 0.4, height: 18),
                  SizedBox(height: 14),
                  BoneRowsCard(count: 1, trailing: 0),
                  SizedBox(height: 22),
                  Bone(share: 0.3, height: 18),
                  SizedBox(height: 14),
                  BoneRowsCard(count: 4),
                ],
              ),
              builder: (context) => _viewModel.status == LoadStatus.failed
                  ? LoadFailedView(
                      message: _viewModel.error,
                      onRetry: _viewModel.load,
                    )
                  : RefreshIndicator(
                      onRefresh: ApiLogger.screens.onRefresh(_viewModel.load),
                      child: _content(_viewModel.earnings),
                    ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _content(Earnings earnings) {
    final account = _viewModel.account;
    return EntranceList(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        StatsCard([
          StatItem(money(earnings.totalPaise), 'Earned', Icons.payments_rounded, IconTone.purple),
          StatItem(money(earnings.paidPaise), 'Paid out', Icons.account_balance_rounded, IconTone.green),
          StatItem(money(earnings.owedPaise), 'Pending', Icons.schedule_rounded, IconTone.orange),
        ]),
        SectionHeader(
          'Payout account',
          actionLabel: account == null ? 'Add' : 'Change',
          onAction: _editAccount,
        ),
        SoftCard(
          onTap: _editAccount,
          child: Row(
            children: [
              const GlossyIcon(Icons.account_balance_rounded, tone: IconTone.blue, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  account?.summary ?? 'Add a bank account to get paid.',
                  style: context.text.titleMedium,
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
        const SectionHeader('Earnings'),
        if (earnings.entries.isEmpty)
          const EmptyNote(
            'Completed orders show here with what you earned from each.',
            icon: Icons.payments_rounded,
            tone: IconTone.green,
          )
        else
          _EntryList(earnings.entries),
        if (earnings.payouts.isNotEmpty) ...[
          const SectionHeader('Payouts'),
          _EntryList(earnings.payouts),
        ],
      ],
    );
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList(this.entries);

  final List<EarningEntry> entries;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    child: Column(
      children: [
        for (final (i, entry) in entries.indexed) ...[
          if (i > 0) const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.title, style: context.text.titleMedium),
                      Text(
                        [
                          _statusLabel(entry.status),
                          if (entry.date != null) shortDate(entry.date!),
                        ].join(' · '),
                        style: context.text.bodySmall.muted(context),
                      ),
                    ],
                  ),
                ),
                Text(money(entry.amountPaise), style: context.text.titleMedium),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

String _statusLabel(String status) {
  final words = status.replaceAll('_', ' ').trim();
  return words.isEmpty ? 'Recorded' : words[0].toUpperCase() + words.substring(1);
}
