import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../theme/rent_easy_theme.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/deposit_card.dart';
import '../../widgets/status_filter_chip.dart' as app_widgets;
import '../../providers/deposit_provider.dart';
import 'invoice_screen.dart';
import 'payments_screen_components.dart';
import 'refund_deposit_screen.dart';

class DepositScreen extends StatefulWidget {
  const DepositScreen({
    super.key,
    this.onInvoiceSelected,
    this.initialInvoiceNumber,
  });

  final VoidCallback? onInvoiceSelected;
  final String? initialInvoiceNumber;

  @override
  State<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends State<DepositScreen> {
  final ScrollController _filterScrollController = ScrollController();
  final ScrollController _depositScrollController = ScrollController();

  bool _showLeftFade = false;
  bool _showRightFade = false;
  bool _showTopFade = false;
  bool _showBottomFade = false;

  @override
  void initState() {
    super.initState();

    _filterScrollController.addListener(_updateFade);
    _depositScrollController.addListener(_updateDepositFade);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialInvoiceNumber != null && mounted) {
        context.read<DepositProvider>().setSelectedStatus(null);
      }
      _updateFade();
      _updateDepositFade();
    });
  }

  void _updateFade() {
    if (!_filterScrollController.hasClients) return;

    final position = _filterScrollController.position;

    final showLeft = position.pixels > 0;
    final showRight = position.pixels < position.maxScrollExtent;

    if (_showLeftFade != showLeft || _showRightFade != showRight) {
      setState(() {
        _showLeftFade = showLeft;
        _showRightFade = showRight;
      });
    }
  }

  void _updateDepositFade() {
    if (!_depositScrollController.hasClients) return;

    final position = _depositScrollController.position;

    final showTop = position.pixels > 0;
    final showBottom = position.pixels < position.maxScrollExtent;

    if (_showTopFade != showTop || _showBottomFade != showBottom) {
      setState(() {
        _showTopFade = showTop;
        _showBottomFade = showBottom;
      });
    }
  }

  @override
  void dispose() {
    _filterScrollController.removeListener(_updateFade);
    _filterScrollController.dispose();

    _depositScrollController.removeListener(_updateDepositFade);
    _depositScrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final depositProvider = context.watch<DepositProvider>();
    final visibleDeposits = depositProvider.visibleDeposits
        .where(
          (deposit) =>
              widget.initialInvoiceNumber == null ||
              deposit.invoiceNumber == widget.initialInvoiceNumber,
        )
        .toList();

    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: AppTopBar(
                title: 'Payments',
                titleSuffix: '${depositProvider.deposits.length} Deposits',
                onAssistantTap: () => _showMessage('AI assistant'),
                onProfileTap: () => _showMessage('Profile'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: buildPaymentsSectionTabs(
                depositsSelected: true,
                onInvoiceTap: widget.onInvoiceSelected ?? _openInvoiceScreen,
                onDepositsTap: () {},
              ),
            ),
            const SizedBox(height: 8),

            // Deposit filters
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                height: 48,
                child: ShaderMask(
                  shaderCallback: (rect) {
                    final colors = <Color>[];
                    final stops = <double>[];

                    if (_showLeftFade) {
                      colors.add(Colors.transparent);
                      stops.add(0.0);

                      colors.add(Colors.black);
                      stops.add(0.02);
                    } else {
                      colors.add(Colors.black);
                      stops.add(0.0);
                    }

                    colors.add(Colors.black);
                    stops.add(_showRightFade ? 0.98 : 1.0);

                    if (_showRightFade) {
                      colors.add(Colors.transparent);
                      stops.add(1.0);
                    }

                    return LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: colors,
                      stops: stops,
                    ).createShader(rect);
                  },
                  blendMode: BlendMode.dstIn,
                  child: ListView(
                    controller: _filterScrollController,
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.hardEdge,
                    children: [
                      _filterChip(depositProvider, 'All', null),
                      _filterChip(
                        depositProvider,
                        'Eligible to Refund',
                        DepositStatus.eligibleToRefund,
                      ),
                      _filterChip(
                        depositProvider,
                        'Checking',
                        DepositStatus.checking,
                      ),
                      _filterChip(
                        depositProvider,
                        'Other',
                        DepositStatus.pending,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            if (depositProvider.errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Unable to load deposits: ${depositProvider.errorMessage}',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: RentEasyTheme.error),
                      ),
                    ),
                    TextButton(
                      onPressed: depositProvider.refresh,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),

            // Deposit list
            Expanded(
              child:
                  depositProvider.isLoading && depositProvider.deposits.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : ShaderMask(
                      shaderCallback: (rect) {
                        final colors = <Color>[];
                        final stops = <double>[];

                        // Top fade: only after scrolling
                        if (_showTopFade) {
                          colors.add(Colors.transparent);
                          stops.add(0.0);

                          colors.add(Colors.black);
                          stops.add(0.03);
                        } else {
                          colors.add(Colors.black);
                          stops.add(0.0);
                        }

                        colors.add(Colors.black);
                        stops.add(_showBottomFade ? 0.97 : 1.0);

                        // Bottom fade: only when more content exists
                        if (_showBottomFade) {
                          colors.add(Colors.transparent);
                          stops.add(1.0);
                        }

                        return LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: colors,
                          stops: stops,
                        ).createShader(rect);
                      },
                      blendMode: BlendMode.dstIn,
                      child: ScrollConfiguration(
                        behavior: const MaterialScrollBehavior().copyWith(
                          overscroll: false,
                        ),
                        child: ListView.separated(
                          controller: _depositScrollController,
                          physics: const ClampingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                          itemCount: visibleDeposits.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final deposit = visibleDeposits[index];

                            return DepositCard(
                              key: ValueKey(deposit.invoiceNumber),
                              invoiceNumber: deposit.invoiceNumber,
                              customerName: deposit.customerName,
                              plateNumber: deposit.plateNumber,
                              status: deposit.status,
                              collectedAmount: deposit.collectedAmount,
                              statusDetail: deposit.statusDetail,
                              refundedAmount: deposit.refundedAmount,
                              onPrimaryAction:
                                  deposit.status ==
                                          DepositStatus.eligibleToRefund ||
                                      deposit.status == DepositStatus.checking
                                  ? () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => RefundDepositScreen(
                                          deposit: deposit,
                                        ),
                                      ),
                                    )
                                  : null,
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(
    DepositProvider depositProvider,
    String label,
    DepositStatus? status,
  ) {
    final selected = depositProvider.selectedStatus == status;
    final count = depositProvider.countFor(status);

    return app_widgets.StatusFilterChip(
      key: Key('deposit-filter-${status?.name ?? 'all'}'),
      label: label,
      count: count,
      selected: selected,
      onSelected: () => depositProvider.setSelectedStatus(status),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$message action is not available yet.')),
    );
  }

  void _openInvoiceScreen() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const InvoiceScreen()),
    );
  }
}
