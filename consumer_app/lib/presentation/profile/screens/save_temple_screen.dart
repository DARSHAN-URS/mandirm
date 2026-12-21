import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../services/api_service.dart';
import '../../../services/devotee_data_service.dart';
import '../../../services/razorpay_service.dart';
import '../../../services/supabase_service.dart';
import '../../common/widgets/app_image.dart';
import '../../common/widgets/mandirm_header.dart';

class SaveTempleScreen extends StatefulWidget {
  const SaveTempleScreen({super.key});

  @override
  State<SaveTempleScreen> createState() => _SaveTempleScreenState();
}

class _SaveTempleScreenState extends State<SaveTempleScreen> {
  static const Color _primaryMaroon = Color(0xFF7B1113);
  static const Color _darkCharcoal = Color(0xFF2C2420);
  static const Color _cardBorder = Color(0xFFEFE6D8);

  List<Map<String, dynamic>> _saveTemples = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSaveTemples();
  }

  Future<void> _loadSaveTemples() async {
    setState(() => _loading = true);
    try {
      final all = await ApiService().getTemples(limit: 100);
      final enabled = all.where((t) {
        final v = t['save_temple_enabled'];
        return v == true || v == 'true' || v == 1;
      }).toList();
      if (mounted) {
        setState(() {
          _saveTemples = enabled;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _openDonationSheet(Map<String, dynamic> temple) {
    final isHi = LocaleService().isHindi;
    final templeName = isHi &&
            temple['name_hi'] != null &&
            temple['name_hi'].toString().isNotEmpty
        ? temple['name_hi'].toString()
        : (temple['name']?.toString() ?? 'Sacred Temple');
    final presets = [101, 251, 501, 1100, 2100, 5100];
    int selectedAmount = 501;
    final customCtrl = TextEditingController();
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final customVal = int.tryParse(customCtrl.text.trim());
            final activeAmount =
                (customVal != null && customVal > 0) ? customVal : selectedAmount;

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom +
                    MediaQuery.of(ctx).padding.bottom +
                    16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isHi ? 'मंदिर संरक्षण दान' : 'Save Temple Donation',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: _primaryMaroon,
                                ),
                              ),
                              Text(
                                templeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _darkCharcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isHi ? 'दान राशि चुनें:' : 'Select Donation Amount:',
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: presets.map((amt) {
                        final isSelected =
                            customCtrl.text.isEmpty && selectedAmount == amt;
                        return InkWell(
                          onTap: () {
                            setSheetState(() {
                              customCtrl.clear();
                              selectedAmount = amt;
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: (MediaQuery.of(ctx).size.width - 56) / 3,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFFFF0F1)
                                  : const Color(0xFFFAFAFA),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? _primaryMaroon
                                    : Colors.grey.shade300,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Text(
                              '₹$amt',
                              style: GoogleFonts.poppins(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? _primaryMaroon
                                    : _darkCharcoal,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: customCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: InputDecoration(
                        labelText: isHi
                            ? 'या अन्य राशि दर्ज करें (₹)'
                            : 'Or enter custom amount (₹)',
                        prefixIcon: const Icon(Icons.currency_rupee, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SafeArea(
                      top: false,
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryMaroon,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: isProcessing
                              ? null
                              : () async {
                                  if (activeAmount <= 0) return;
                                  setSheetState(() => isProcessing = true);
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  try {
                                    final user = SupabaseService().currentUser;
                                    final profile =
                                        SupabaseService().currentProfile;
                                    final devoteeName = profile?.fullName ??
                                        (user?.userMetadata?['full_name']
                                            as String?) ??
                                        'Devotee';
                                    final refId =
                                        'SAVE_${temple['id']}_${DateTime.now().millisecondsSinceEpoch % 100000}';
                                    final payRes =
                                        await RazorpayService().openPayment(
                                      amount: activeAmount.toDouble(),
                                      referenceType: 'save_temple',
                                      referenceId: refId,
                                      devoteeName: devoteeName,
                                      devoteeEmail: user?.email,
                                      devoteePhone:
                                          profile?.phoneNumber ?? user?.phone,
                                      title: 'Mandirm Save Temple',
                                      description:
                                          'Save Temple Donation: $templeName',
                                    );
                                    setSheetState(() => isProcessing = false);
                                    if (payRes.isSuccess) {
                                      DevoteeDataService().addBooking({
                                        'id': refId,
                                        'title': isHi
                                            ? 'मंदिर संरक्षण दान: $templeName'
                                            : 'Save Temple Donation: $templeName',
                                        'mandir': templeName,
                                        'date': isHi ? 'आज' : 'Today',
                                        'amount': '₹$activeAmount',
                                        'status': 'Confirmed',
                                        'devoteeName': devoteeName,
                                      });
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            isHi
                                                ? '🙏 $templeName के लिए ₹$activeAmount का पावन दान सफल रहा!'
                                                : '🙏 Thank you! Your ₹$activeAmount Save Temple donation to $templeName succeeded!',
                                          ),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                    } else if (payRes.errorMessage != null) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(payRes.errorMessage!),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    setSheetState(() => isProcessing = false);
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          isHi
                                              ? 'दान विफल रहा: $e'
                                              : 'Donation failed: $e',
                                        ),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                  }
                                },
                          child: isProcessing
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  isHi
                                      ? '₹$activeAmount दान करें →'
                                      : 'Donate ₹$activeAmount Now →',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isHi = LocaleService().isHindi;
    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F3),
      body: Column(
        children: [
          const MandirmHeader(),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6B0B14), Color(0xFF470409)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isHi ? '🙏 मंदिर संरक्षण अभियान (Save Temple)' : '🙏 Save Temple Initiative',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFFFE082),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isHi
                      ? 'प्राचीन मंदिरों के जीर्णोद्धार, नित्य पूजा व संरक्षण में अपना पावन सहयोग दें।'
                      : 'Contribute towards the restoration, daily rituals, and preservation of sacred temples.',
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: Colors.white.withAlpha(230),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: _primaryMaroon),
                  )
                : _saveTemples.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.temple_hindu_rounded,
                                size: 48,
                                color: _primaryMaroon,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                isHi
                                    ? 'अभी कोई मंदिर संरक्षण अभियान सक्रिय नहीं है'
                                    : 'No temples are currently listed under Save Temple',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _darkCharcoal,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isHi
                                    ? 'एडमिन द्वारा जोड़े गए मंदिर यहाँ दिखाई देंगे।'
                                    : 'Temples enabled by the Admin for donations will appear here.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: _primaryMaroon,
                        onRefresh: _loadSaveTemples,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          itemCount: _saveTemples.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, idx) {
                            final temple = _saveTemples[idx];
                            final name = isHi &&
                                    temple['name_hi'] != null &&
                                    temple['name_hi'].toString().isNotEmpty
                                ? temple['name_hi'].toString()
                                : (temple['name']?.toString() ?? 'Sacred Temple');
                            final city = isHi &&
                                    temple['city_hi'] != null &&
                                    temple['city_hi'].toString().isNotEmpty
                                ? temple['city_hi'].toString()
                                : (temple['city']?.toString() ?? '');
                            final state = isHi &&
                                    temple['state_hi'] != null &&
                                    temple['state_hi'].toString().isNotEmpty
                                ? temple['state_hi'].toString()
                                : (temple['state']?.toString() ?? '');
                            final note = (temple['save_temple_note']
                                        ?.toString()
                                        .trim()
                                        .isNotEmpty ??
                                    false)
                                ? temple['save_temple_note'].toString()
                                : (isHi &&
                                        temple['description_hi'] != null &&
                                        temple['description_hi']
                                            .toString()
                                            .isNotEmpty
                                    ? temple['description_hi'].toString()
                                    : (temple['description']?.toString() ?? ''));
                            final imgUrl = temple['image_url']?.toString() ??
                                AppConstants.chadavaTempleKashiAsset;

                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: _cardBorder),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(10),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(15),
                                    ),
                                    child: AppImage(
                                      imageUrl: imgUrl,
                                      height: 165,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: GoogleFonts.poppins(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: _darkCharcoal,
                                          ),
                                        ),
                                        if (city.isNotEmpty || state.isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 2),
                                            child: Text(
                                              '📍 ${[city, state].where((s) => s.isNotEmpty).join(', ')}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: _primaryMaroon,
                                              ),
                                            ),
                                          ),
                                        if (note.isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 6),
                                            child: Text(
                                              note,
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Colors.grey.shade700,
                                              ),
                                            ),
                                          ),
                                        const SizedBox(height: 12),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 44,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: _primaryMaroon,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                            onPressed: () =>
                                                _openDonationSheet(temple),
                                            icon: const Icon(
                                              Icons.volunteer_activism_rounded,
                                              size: 18,
                                            ),
                                            label: Text(
                                              isHi
                                                  ? 'मंदिर हेतु दान करें'
                                                  : 'Donate to Save Temple',
                                              style: GoogleFonts.poppins(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
