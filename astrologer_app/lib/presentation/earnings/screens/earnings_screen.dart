import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../services/api/api_service.dart';
import '../../../services/auth/auth_service.dart';
import '../../../services/razorpay/razorpay_service.dart';
import '../../common/widgets/app_image.dart';
import '../../common/widgets/mandirm_header.dart';

class AstrologerEarningsScreen extends StatefulWidget {
  const AstrologerEarningsScreen({super.key});

  @override
  State<AstrologerEarningsScreen> createState() => _AstrologerEarningsScreenState();
}

class _AstrologerEarningsScreenState extends State<AstrologerEarningsScreen> {
  double _walletBalance = 0.0;
  double _pendingSettlement = 0.0;
  int _completedConsultations = 0;
  final List<Map<String, dynamic>> _payoutTransactions = [];

  @override
  void initState() {
    super.initState();
    _loadEarnings();
  }

  void _loadEarnings() async {
    final astroId = AuthService().currentAstrologerId;
    if (astroId.isEmpty) return;
    try {
      final res = await ApiService().getAstrologerEarnings(astroId);
      if (res != null && mounted) {
        setState(() {
          _walletBalance = (res['wallet_balance'] as num?)?.toDouble() ?? 0.0;
          _pendingSettlement = (res['total_earned'] as num?)?.toDouble() ?? 0.0;
          _completedConsultations = (res['completed_consultations'] as num?)?.toInt() ?? 0;
        });
      }
    } catch (_) {}

    try {
      final payouts = await ApiService().getAstrologerPayouts(astroId);
      if (mounted) {
        setState(() {
          _payoutTransactions.clear();
          for (var p in payouts) {
            _payoutTransactions.add({
              'id': p['id']?.toString() ?? 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
              'desc': p['bank_account'] != null
                  ? 'Settled to Bank •••• ${p['bank_account'].toString().length > 4 ? p['bank_account'].toString().substring(p['bank_account'].toString().length - 4) : 'Acct'}'
                  : (p['upi_id'] != null ? 'Settled to UPI ${p['upi_id']}' : 'Bank Settlement'),
              'amount': '₹${((p['amount'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(0)}',
              'date': p['created_at']?.toString().split('T').first ?? 'Recent',
              'is_success': (p['status'] ?? 'Processing').toString().toLowerCase() != 'failed',
            });
          }
        });
      }
    } catch (_) {}
  }

  void _requestWithdrawal() {
    if (_walletBalance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No funds available for withdrawal yet.', style: GoogleFonts.poppins()),
          backgroundColor: AppColors.statusOffline,
        ),
      );
      return;
    }

    final currentPhone = AuthService().currentProfile?.phone ?? '';
    final defaultUpi = currentPhone.isNotEmpty
        ? '${currentPhone.replaceAll('+', '').replaceAll(' ', '')}@upi'
        : '';
    final destinationController = TextEditingController(text: defaultUpi);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFDF8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Withdraw Earnings',
              style: TextStyle(fontFamily: 'Headway', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'Available for instant payout: ₹${_walletBalance.toStringAsFixed(0)}',
              style: GoogleFonts.poppins(fontSize: 13, color: AppColors.primaryMaroon, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 18),
            Text(
              'Payout Destination (UPI ID or Bank Account)',
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: destinationController,
              decoration: InputDecoration(
                hintText: 'e.g. mobile@upi or Bank Account Number',
                prefixIcon: const Icon(Icons.account_balance_wallet, color: AppColors.primaryMaroon),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.lightBorder)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.lightBorder)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primaryMaroon)),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryMaroon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final destination = destinationController.text.trim();
                  if (destination.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Please enter a valid UPI ID or Bank Account', style: GoogleFonts.poppins()),
                        backgroundColor: AppColors.statusOffline,
                      ),
                    );
                    return;
                  }
                  Navigator.pop(ctx);
                  final requestedAmount = _walletBalance;
                  final astroId = AuthService().currentAstrologerId;
                  if (astroId.isEmpty) return;

                  try {
                    final isUpi = destination.contains('@');
                    final res = await ApiService().requestAstrologerPayout(
                      astroId,
                      amount: requestedAmount,
                      upiId: isUpi ? destination : null,
                      bankAccount: !isUpi ? destination : null,
                    );
                    if (!mounted) return;
                    setState(() {
                      _walletBalance = (res?['new_wallet_balance'] as num?)?.toDouble() ?? 0.0;
                      _payoutTransactions.insert(0, {
                        'id': 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
                        'desc': isUpi ? 'Transfer to UPI $destination' : 'Transfer to Bank $destination',
                        'amount': '₹${requestedAmount.toStringAsFixed(0)}',
                        'date': 'Today, Just now',
                        'is_success': true,
                      });
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Payout request of ₹${requestedAmount.toStringAsFixed(0)} processed on Mandirm server! Funds will settle shortly.'),
                        backgroundColor: AppColors.statusOnline,
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Payout request error: $e'),
                        backgroundColor: AppColors.statusOffline,
                      ),
                    );
                  }
                },
                child: Text('Confirm Payout Transfer', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService().locale,
      builder: (context, locale, _) {
        final isHi = locale == LocaleService.hi;
        return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: Column(
        children: [
          // Unified Mandirm Header (same as consumer app)
          const MandirmHeader(),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Big Wallet Balance Card with Devotional Maroon & Gold styling
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryMaroon, AppColors.kumkumMaroon, Color(0xFF991B1B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.marigoldGold.withOpacity(0.4)),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryMaroon.withOpacity(0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -15,
                          bottom: -15,
                          child: Opacity(
                            opacity: 0.12,
                            child: Image.asset(
                              AppConstants.flameLogoAsset,
                              width: 120,
                              height: 120,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const SizedBox(),
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isHi ? 'निकासी योग्य दक्षिणा शेष' : 'Withdrawable Balance',
                              style: GoogleFonts.poppins(color: const Color(0xFFFFF6E5), fontSize: 13),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)),
                              child: Text(
                                isHi ? 'ऑटो-सेटलमेंट सक्रिय' : 'Auto-Settlement ON',
                                style: GoogleFonts.poppins(color: Colors.white, fontSize: 10),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.currency_rupee, color: Color(0xFFFFD54F), size: 30),
                            Text(
                              _walletBalance.toStringAsFixed(0),
                              style: TextStyle(fontFamily: 'Headway', fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text(
                              isHi
                                  ? 'प्रक्रियाधीन T+1 राशि: ₹${_pendingSettlement.toStringAsFixed(0)}'
                                  : 'Pending T+1 Clearing: ₹${_pendingSettlement.toStringAsFixed(0)}',
                              style: GoogleFonts.poppins(color: const Color(0xFFFFF6E5).withOpacity(0.8), fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primaryMaroon,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.account_balance_wallet, size: 18),
                            label: Text(
                              isHi ? 'बैंक खाते में ट्रांसफर करें' : 'Withdraw Payout',
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
                            ),
                            onPressed: _walletBalance > 0 ? _requestWithdrawal : null,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFD54F),
                              foregroundColor: const Color(0xFF4A0404),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.add_circle_outline, size: 16),
                            label: Text(
                              isHi ? '+ वॉलेट रीचार्ज करें (Razorpay)' : '+ Top-up Wallet (Razorpay)',
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            onPressed: _showRechargeModal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
                  const SizedBox(height: 18),

                  // Acharya Festival Payout Incentive Banner with Image
                  Container(
                    width: double.infinity,
                    height: 95,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.lightBorder),
                      boxShadow: const [
                        BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2)),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppImage.network(
                            AppConstants.cdnUrl(AppConstants.astroFeatureGraphic),
                            fallbackAsset: AppConstants.astroBannerArt,
                            fit: BoxFit.cover,
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primaryMaroon.withOpacity(0.92),
                                  AppColors.primaryMaroon.withOpacity(0.72),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                const Icon(Icons.stars_rounded, color: Color(0xFFFFD54F), size: 28),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        isHi
                                            ? '॥ विशेष आचार्य प्रोत्साहन (15% बोनस) ॥'
                                            : '॥ Special Acharya Incentive (15% Bonus) ॥',
                                        style: TextStyle(fontFamily: 'Headway', 
                                          color: const Color(0xFFFFD54F),
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        isHi
                                            ? 'शुभ मुहूर्त व संध्या के समय परामर्श करने पर 15% अतिरिक्त दक्षिणा पाएं।'
                                            : 'Earn 15% extra payout on consultations during Shubh Muhurat and evening hours.',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Service Breakdown
                  Text(
                    isHi ? 'परामर्श प्रकार के अनुसार आय' : 'Earnings by Consultation Type',
                    style: TextStyle(fontFamily: 'Headway', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _buildTypeCard(isHi ? 'वीडियो कॉल' : 'Video Calls', '₹${(_pendingSettlement * 0.55).toStringAsFixed(0)}', _pendingSettlement > 0 ? '55%' : '0%', Icons.videocam, AppColors.primaryMaroon)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildTypeCard(isHi ? 'ऑडियो कॉल' : 'Voice Calls', '₹${(_pendingSettlement * 0.35).toStringAsFixed(0)}', _pendingSettlement > 0 ? '35%' : '0%', Icons.phone, AppColors.deepAmber)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildTypeCard(isHi ? 'वैदिक चैट' : 'Vedic Chat', '₹${(_pendingSettlement * 0.10).toStringAsFixed(0)}', _pendingSettlement > 0 ? '10%' : '0%', Icons.chat, AppColors.statusOnline)),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Payout History
                  Text(
                    isHi ? 'हाल के भुगतान लेन-देन' : 'Recent Payout Transactions',
                    style: TextStyle(fontFamily: 'Headway', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),
                  if (_payoutTransactions.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.lightBorder),
                      ),
                      child: Center(
                        child: Text(
                          isHi ? 'अभी तक कोई भुगतान निकासी अनुरोध नहीं किया गया है।' : 'No payout withdrawals requested yet.',
                          style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    ..._payoutTransactions.map(
                      (tx) => _buildPayoutRow(
                        tx['id'] as String,
                        tx['desc'] as String,
                        tx['amount'] as String,
                        tx['date'] as String,
                        tx['is_success'] as bool,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
      },
    );
  }

  Widget _buildTypeCard(String title, String amount, String share, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 4,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(amount, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          Text(title, style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildEarningsSupportCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.marigoldGold.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: AppColors.primaryMaroon,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Acharya Payout & Banking Help',
                      style: const TextStyle(
                        fontFamily: 'Headway',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Instant bank settlements, TDS inquiries & payout support',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: AppColors.lightBorder, height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.email_outlined, size: 14, color: AppColors.deepAmber),
                  const SizedBox(width: 6),
                  Text(
                    'astro@mandirm.in',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryMaroon,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.help_outline, size: 14, color: AppColors.deepAmber),
                  const SizedBox(width: 6),
                  Text(
                    'helpline@mandirm.in',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryMaroon,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showRechargeModal() {
    double selectedAmount = 500.0;
    final customCtrl = TextEditingController(text: '500');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFDF8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.primaryMaroon.withOpacity(0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.add_card_rounded, color: AppColors.primaryMaroon, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    LocaleService().isHindi ? 'वॉलेट रीचार्ज करें' : 'Top-up Astrologer Wallet',
                    style: TextStyle(fontFamily: 'Headway', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                LocaleService().isHindi
                    ? 'त्वरित रेजरपे (UPI / कार्ड / नेटबैंकिंग) भुगतान'
                    : 'Instant Razorpay gateway (UPI, Cards, NetBanking)',
                style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              Row(
                children: [200.0, 500.0, 1000.0, 2000.0].map((amt) {
                  final isSelected = selectedAmount == amt;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        onTap: () {
                          setModalState(() {
                            selectedAmount = amt;
                            customCtrl.text = amt.toInt().toString();
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primaryMaroon : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: isSelected ? AppColors.primaryMaroon : AppColors.lightBorder),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '₹${amt.toInt()}',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: customCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Amount (₹)',
                  prefixIcon: const Icon(Icons.currency_rupee, color: AppColors.primaryMaroon),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.lightBorder)),
                ),
                onChanged: (val) {
                  final parsed = double.tryParse(val);
                  if (parsed != null) setModalState(() => selectedAmount = parsed);
                },
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryMaroon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.security, size: 18, color: Color(0xFFFFD54F)),
                  label: Text(
                    'Pay ₹${selectedAmount.toInt()} via Razorpay',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final profile = AuthService().currentProfile;
                    final rechargeRefId = 'ASTRO-TOPUP-${DateTime.now().millisecondsSinceEpoch}';

                    final result = await AstrologerRazorpayService().openPayment(
                      amount: selectedAmount,
                      referenceType: 'wallet_recharge',
                      referenceId: rechargeRefId,
                      astrologerName: profile?.name,
                      astrologerEmail: profile?.email,
                      astrologerPhone: profile?.phone,
                      title: 'Mandirm Astrologer Portal',
                      description: 'Astrologer Wallet Top-up (₹${selectedAmount.toInt()})',
                      isWalletRecharge: true,
                    );

                    if (result.isSuccess) {
                      if (mounted) {
                        setState(() {
                          _walletBalance = result.updatedWalletBalance ?? (_walletBalance + selectedAmount);
                          _payoutTransactions.insert(0, {
                            'id': 'TOPUP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
                            'desc': 'Wallet Top-up via Razorpay',
                            'amount': '+₹${selectedAmount.toInt()}',
                            'date': 'Today, Just now',
                            'is_success': true,
                          });
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                const Icon(Icons.check_circle, color: Colors.white),
                                const SizedBox(width: 8),
                                Text('Wallet topped up successfully! Balance: ₹${_walletBalance.toInt()}'),
                              ],
                            ),
                            backgroundColor: AppColors.statusOnline,
                          ),
                        );
                      }
                    } else if (result.errorMessage != null && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(result.errorMessage!),
                          backgroundColor: AppColors.statusOffline,
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPayoutRow(String txnId, String desc, String amount, String date, bool isSuccess) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 4,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.statusOnline.withOpacity(0.12), shape: BoxShape.circle),
            child: const Icon(Icons.arrow_downward, color: AppColors.statusOnline, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(desc, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                Text('$txnId • $date', style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Text(
            amount,
            style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primaryMaroon),
          ),
        ],
      ),
    );
  }
}
