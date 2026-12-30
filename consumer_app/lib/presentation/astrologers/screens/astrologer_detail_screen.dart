import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/l10n/entity_localizer.dart';
import '../../../core/l10n/google_translate_service.dart';
import '../../../services/devotee_data_service.dart';
import '../../common/widgets/mandirm_header.dart';
import '../../consultations/screens/consultations_screen.dart';
import '../widgets/astrologer_consultation_modals.dart';
import '../widgets/devotee_birth_details_sheet.dart';

class AstrologerDetailScreen extends StatefulWidget {
  final Map<String, dynamic>? astrologer;

  const AstrologerDetailScreen({super.key, this.astrologer});

  @override
  State<AstrologerDetailScreen> createState() => _AstrologerDetailScreenState();
}

class _AstrologerDetailScreenState extends State<AstrologerDetailScreen> {
  int _selectedTabIndex = 0; // 0: About, 1: Expertise, 2: Availability
  bool _isFollowing = false;
  bool _isBioExpanded = false;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _expertiseKey = GlobalKey();
  final GlobalKey _availabilityKey = GlobalKey();

  List<Map<String, dynamic>> get _tabs {
    final isHi = LocaleService().isHindi;
    return [
      {'label': isHi ? 'परिचय' : 'About', 'icon': Icons.person_rounded},
      {'label': isHi ? 'विशेषज्ञता' : 'Expertise', 'icon': Icons.stars_rounded},
      {'label': isHi ? 'उपलब्धता' : 'Availability', 'icon': Icons.calendar_month_outlined},
    ];
  }

  void _scrollToSection(int index) {
    setState(() => _selectedTabIndex = index);
    final key = index == 0
        ? _aboutKey
        : (index == 1 ? _expertiseKey : _availabilityKey);
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignment: 0.08,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    GoogleTranslateService().version.addListener(_onTranslationUpdate);
    _translateMissingHindiFields();
  }

  void _onTranslationUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    GoogleTranslateService().version.removeListener(_onTranslationUpdate);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _translateMissingHindiFields() async {
    if (!LocaleService().isHindi) return;
    final gt = GoogleTranslateService();
    await gt.warmUp();
    final raw = widget.astrologer;
    if (raw == null) return;
    bool changed = false;

    final bio = (raw['bio'] ?? '').toString().trim();
    final bioHi = (raw['bio_hi'] ?? '').toString().trim();
    if (bioHi.isEmpty && GoogleTranslateService.needsHindiTranslation(bio)) {
      final res = await gt.translateToHindi(bio);
      if (res != null && res.isNotEmpty) changed = true;
    }

    final spec = (raw['specialties'] ?? raw['specialities'] ?? '').toString().trim();
    final specHi = (raw['specialities_hi'] ?? '').toString().trim();
    if (specHi.isEmpty && GoogleTranslateService.needsHindiTranslation(spec)) {
      final res = await gt.translateToHindi(spec);
      if (res != null && res.isNotEmpty) changed = true;
    }

    if (changed && mounted) setState(() {});
  }

  Map<String, dynamic> get _astro {
    final base = widget.astrologer ?? {
      'id': 'ast_rajesh',
      'name': 'Pandit Acharya Rajesh Sharma',
      'badge': 'Top Rated',
      'badgeIcon': Icons.emoji_events_rounded,
      'isVerified': true,
      'specialties': 'Vedic Astrology • Kundli Analysis • Marriage • Career',
      'rating': '4.9',
      'reviews': '(12,350+ reviews)',
      'sessions': '1180 sessions',
      'experience': '15+ Years Experience',
      'languages': 'Hindi, English',
      'isOnline': true,
      'price': '₹15/min',
      'priceNumeric': 15,
      'originalPrice': '',
      'imageAsset': AppConstants.astroRajeshAsset,
    };
    return EntityLocalizer.localizeAstrologer(base, LocaleService().isHindi);
  }

  void _onConsultationCompleted({required bool isVideo}) {
    final consultationId = 'CNS-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final rate = (_astro['priceNumeric'] is num ? (_astro['priceNumeric'] as num).toInt() : 15);
    final consultation = {
      'id': consultationId,
      'astrologerName': _astro['name'] ?? 'Vedic Astrologer',
      'specialty': _astro['specialty'] ?? 'Vedic • Kundali',
      'date': 'Today, Just Now',
      'duration': '15 mins',
      'amount': '₹${rate * 15}',
      'remedy': 'Chant Om Namah Shivaya 108 times daily; donate yellow fruits or sweets on Thursdays.',
      'rating': 5.0,
    };

    DevoteeDataService().addConsultation(consultation);

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ConsultationsScreen()),
    );
  }

  void _openCallDialog() {
    final isAi = _astro['isAi'] == true ||
        _astro['is_ai'] == 1 ||
        _astro['is_ai'] == true ||
        _astro['id']?.toString().startsWith('astro_ai_') == true ||
        _astro['id'] == 'ast_ai_jyotish' ||
        (_astro['name']?.toString().toLowerCase().contains('ai') ?? false);
    if (isAi) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(LocaleService().isHindi
              ? 'इस ज्योतिषी के साथ केवल टेक्स्ट चैट परामर्श उपलब्ध है।'
              : 'Text chat consultation only is available for this astrologer.'),
          backgroundColor: const Color(0xFF7A0C16),
        ),
      );
      _openChatModal();
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => LiveConsultationCallDialog(
        astrologer: _astro,
        isVideo: false,
        onFinished: () {
          _onConsultationCompleted(isVideo: false);
        },
      ),
    );
  }

  void _openChatModal() async {
    // 1. Ask devotee details once if not already filled
    final hasDetails = DevoteeDataService().hasBirthDetails;
    if (!hasDetails) {
      final saved = await DevoteeBirthDetailsSheet.show(context, astrologer: _astro);
      if (saved == null || !mounted) return;
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => LiveChatModal(
        astrologer: _astro,
        onFinished: () {
          _onConsultationCompleted(isVideo: false);
        },
      ),
    );
  }

  void _openGiftDialog() {
    showDialog(
      context: context,
      builder: (ctx) => GiftOfferingDialog(astrologer: _astro),
    );
  }

  @override
  Widget build(BuildContext context) {
    final astro = _astro;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F2),
      body: Column(
        children: [
          // 1. Unified Top Mandirm Header
          MandirmHeader(
            showBackButton: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Share Button
                IconButton(
                  icon: const Icon(Icons.share_outlined,
                      color: Color(0xFF2C2420), size: 20),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Sharing profile of ${astro['name']}...'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 8),

                // More Menu ⋮
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded,
                      color: Color(0xFF2C2420), size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onSelected: (val) {
                    if (val == 'history') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ConsultationsScreen()),
                      );
                    } else if (val == 'help') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Mandirm Astrologer Support: support@mandirm.in'),
                          backgroundColor: Color(0xFF7A0C16),
                        ),
                      );
                    }
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(
                      value: 'history',
                      child: Row(
                        children: [
                          Icon(Icons.history_rounded, size: 18, color: Color(0xFF7A0C16)),
                          SizedBox(width: 8),
                          Text('Past Consultations'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'help',
                      child: Row(
                        children: [
                          Icon(Icons.help_outline_rounded, size: 18, color: Color(0xFF7A0C16)),
                          SizedBox(width: 8),
                          Text('Help & Support'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. Scrollable Profile Body
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Astrologer Header Profile Card
                  _buildProfileHeader(astro),

                  const SizedBox(height: 12),

                  // High Satisfaction Callout Banner ("67% users rated 4.5★ or above")
                  _buildSatisfactionBanner(),

                  const SizedBox(height: 14),

                  // Pricing & Gift Bar ("Trial Offer: ₹ 5/Min", "Gift 🎁")
                  _buildPricingAndGiftBar(astro),

                  const SizedBox(height: 14),

                  // Horizontal Nav Tabs (About, Expertise, Reviews, Availability, Gallery)
                  _buildNavTabs(),

                  const SizedBox(height: 16),

                  // Section: About Me
                  Container(key: _aboutKey, child: _buildAboutMeSection(astro)),

                  const SizedBox(height: 16),

                  // Section: Expertise
                  Container(key: _expertiseKey, child: _buildExpertiseSection(astro)),

                  const SizedBox(height: 16),

                  // Section: Availability
                  Container(key: _availabilityKey, child: _buildAvailabilitySection(astro)),
                ],
              ),
            ),
          ),
        ],
      ),

      // 3. Sticky Bottom Action Bar: "CHAT" (Green) & "CALL" (Crimson)
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          MediaQuery.of(context).padding.bottom > 0
              ? MediaQuery.of(context).padding.bottom + 6
              : 14,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xFFEFE6D6), width: 1.1),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 10,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: Builder(
          builder: (context) {
            final isAi = astro['isAi'] == true ||
                astro['is_ai'] == 1 ||
                astro['is_ai'] == true ||
                astro['id']?.toString().startsWith('astro_ai_') == true ||
                astro['id'] == 'ast_ai_jyotish' ||
                (astro['name']?.toString().toLowerCase().contains('ai') ?? false);

            if (isAi) {
              return SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _openChatModal,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7A0C16),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        LocaleService().isHindi
                            ? 'चैट परामर्श शुरू करें (₹${_astro['priceNumeric'] ?? 15}/मिनट)'
                            : 'START CHAT (₹${_astro['priceNumeric'] ?? 15}/min)',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Row(
              children: [
                // Left Button: CHAT (Outlined Green with WhatsApp/Chat icon)
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: _openChatModal,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF16A34A), width: 1.8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        backgroundColor: Colors.white,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.chat_bubble_rounded,
                              color: Color(0xFF16A34A), size: 19),
                          const SizedBox(width: 8),
                          Text(
                            'CHAT',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF16A34A),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 14),

                // Right Button: CALL (Filled Crimson with Phone icon)
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: _openCallDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B1E1E),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.phone_rounded,
                              color: Colors.white, size: 19),
                          const SizedBox(width: 8),
                          Text(
                            'CALL',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Profile Header Row: Avatar, Name, Ratings, Experience, "+ Follow", "Available Now"
  Widget _buildProfileHeader(Map<String, dynamic> astro) {
    final imageAsset = astro['imageAsset']?.toString() ?? AppConstants.astroRajeshAsset;
    final rawAvatar = (astro['avatarUrl'] ?? astro['avatar_url'] ?? '').toString().trim();
    final avatarUrl = rawAvatar.startsWith('/') ? 'https://mandirm.in$rawAvatar' : rawAvatar;
    final isOnline = astro['isOnline'] == true ||
        astro['is_online'] == true ||
        astro['is_online'] == 1;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Circular Avatar with Green Ring & Online Dot
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF16A34A), width: 2.2),
              ),
              child: ClipOval(
                child: (avatarUrl.isNotEmpty && (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://')))
                    ? Image.network(
                        avatarUrl,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.asset(
                          imageAsset,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 72,
                            height: 72,
                            color: const Color(0xFFFBEBC7),
                            child: const Center(
                              child: Text('🧘‍♂️', style: TextStyle(fontSize: 34)),
                            ),
                          ),
                        ),
                      )
                    : Image.asset(
                        imageAsset,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 72,
                          height: 72,
                          color: const Color(0xFFFBEBC7),
                          child: const Center(
                            child: Text('🧘‍♂️', style: TextStyle(fontSize: 34)),
                          ),
                        ),
                      ),
              ),
            ),

            // Online/Offline Dot at bottom-right of avatar
            Positioned(
              bottom: 2,
              right: 2,
              child: Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  color: isOnline ? const Color(0xFF16A34A) : const Color(0xFF9CA3AF),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.2),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(width: 12),

        // Astrologer Information & Actions
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Name + Verified Badge
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      astro['name']?.toString() ?? 'Astrologer',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF231E1B),
                        height: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.verified_rounded,
                    color: Color(0xFF2563EB),
                    size: 17,
                  ),
                ],
              ),

              const SizedBox(height: 4),

              // Languages Row
              Row(
                children: [
                  const Text('A/अ',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B6560))),
                  const SizedBox(width: 6),
                  Text(
                    astro['languages'] as String? ?? 'Hindi, English',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: const Color(0xFF5A4E46),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 3),

              // Rating Row
              Row(
                children: [
                  const Icon(Icons.star_rounded,
                      color: Color(0xFFEAB308), size: 15),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${astro['rating'] ?? '4.9'} ${LocaleService().isHindi ? 'रेटिंग' : 'Rating'} ${astro['reviews'] ?? (LocaleService().isHindi ? '(12,350+ समीक्षाएं)' : '(12,350+ reviews)')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF332D29),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 3),

              // Experience Row
              Row(
                children: [
                  const Icon(Icons.calendar_month_outlined,
                      size: 13, color: Color(0xFF6B6560)),
                  const SizedBox(width: 5),
                  Text(
                    astro['experience'] as String? ?? '15+ Years Experience',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: const Color(0xFF5A4E46),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Right side: "+ Follow" button & "Available Now"
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                setState(() => _isFollowing = !_isFollowing);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(_isFollowing
                        ? (LocaleService().isHindi
                            ? '${astro['name']} को फॉलो किया गया'
                            : 'Now following ${astro['name']}')
                        : (LocaleService().isHindi
                            ? '${astro['name']} को अनफॉलो किया गया'
                            : 'Unfollowed ${astro['name']}')),
                    duration: const Duration(seconds: 1),
                    backgroundColor: const Color(0xFF8B1E1E),
                  ),
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: _isFollowing ? const Color(0xFF8B1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF8B1E1E), width: 1.1),
                ),
                child: Text(
                  _isFollowing
                      ? (LocaleService().isHindi ? '✓ फॉलो किया' : '✓ Following')
                      : (LocaleService().isHindi ? '+ फॉलो करें' : '+ Follow'),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _isFollowing ? Colors.white : const Color(0xFF8B1E1E),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // "🟢 Available Now" / "Offline"
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: isOnline ? const Color(0xFF16A34A) : const Color(0xFF9CA3AF),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  isOnline
                      ? (LocaleService().isHindi ? 'अभी उपलब्ध' : 'Available Now')
                      : (LocaleService().isHindi ? 'ऑफलाइन' : 'Offline'),
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isOnline ? const Color(0xFF16A34A) : const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// High Satisfaction Callout Banner: "❤️ 67% users rated 4.5★ or above"
  Widget _buildSatisfactionBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.0),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('❤️ ', style: TextStyle(fontSize: 13)),
          Text(
            LocaleService().isHindi
                ? '67% उपयोगकर्ताओं ने 4.5★ या अधिक रेटिंग दी'
                : '67% users rated 4.5★ or above',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF78350F),
            ),
          ),
        ],
      ),
    );
  }

  /// Sacred Guidance & Gift Bar: "100% Authentic & Sacred", "Gift 🎁"
  Widget _buildPricingAndGiftBar(Map<String, dynamic> astro) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Left: Sacred Guidance Status (No charges/rates mentioned)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_user_rounded,
                    size: 15, color: Color(0xFF16A34A)),
                const SizedBox(width: 4),
                Text(
                  LocaleService().isHindi ? '100% प्रामाणिक एवं सत्यापित' : '100% Authentic & Sacred',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF16A34A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              LocaleService().isHindi
                  ? '₹${_astro['priceNumeric'] ?? 15}/मिनट • वैदिक चैट परामर्श'
                  : '₹${_astro['priceNumeric'] ?? 15}/min • Vedic Chat',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF7A0C16),
              ),
            ),
          ],
        ),

        // Right: "Gift 🎁" Button
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _openGiftDialog,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFED7AA), width: 1.1),
            ),
            child: Row(
              children: [
                const Icon(Icons.card_giftcard_rounded,
                    color: Color(0xFFB91C1C), size: 18),
                const SizedBox(width: 6),
                Text(
                  LocaleService().isHindi ? 'उपहार' : 'Gift',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFB91C1C),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Horizontal Nav Tabs: About, Expertise, Reviews, Availability, Gallery
  Widget _buildNavTabs() {
    return Column(
      children: [
        SizedBox(
          height: 38,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _tabs.length,
            itemBuilder: (context, i) {
              final tab = _tabs[i];
              final isSelected = _selectedTabIndex == i;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _scrollToSection(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF8B1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF8B1E1E)
                            : const Color(0xFFEDE4D4),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tab['icon'] as IconData,
                          size: 15,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF8B1E1E),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tab['label'] as String,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF3E332E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 6),

        // Underline Indicator for Active Tab
        Row(
          children: [
            Container(
              width: 80,
              height: 3,
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF8B1E1E),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Section: About Me Card
  Widget _buildAboutMeSection(Map<String, dynamic> astro) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE4D4), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            LocaleService().isHindi ? 'मेरे बारे में' : 'About Me',
            style: TextStyle(fontFamily: 'Headway', 
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF4A1005),
            ),
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final isHi = LocaleService().isHindi;
              final adminBioHi = astro['bio_hi']?.toString().trim() ?? '';
              final adminBio = astro['bio']?.toString().trim() ?? '';
              final gtBio = isHi && adminBioHi.isEmpty ? (GoogleTranslateService().getCached(adminBio) ?? '') : '';
              final hasRealBio = (isHi && (adminBioHi.isNotEmpty || gtBio.isNotEmpty)) || adminBio.isNotEmpty;
              final displayBio = isHi
                  ? (adminBioHi.isNotEmpty
                      ? adminBioHi
                      : (gtBio.isNotEmpty
                          ? gtBio
                          : (adminBio.isNotEmpty
                              ? adminBio
                              : '${astro['name']} एक अनुभवी वैदिक ज्योतिषाचार्य हैं, जिन्हें कुंडली विश्लेषण, विवाह, करियर, स्वास्थ्य और जीवन मार्गदर्शन में गहन अनुभव है।')))
                  : (adminBio.isNotEmpty
                      ? adminBio
                      : '${astro['name']} is a Vedic astrologer with over 15 years of experience in Kundli analysis, marriage, career, health and life guidance.');
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayBio,
                    maxLines: _isBioExpanded || !hasRealBio ? null : 4,
                    overflow: _isBioExpanded || !hasRealBio ? TextOverflow.visible : TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF5A4E46),
                      height: 1.45,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () {
                setState(() => _isBioExpanded = !_isBioExpanded);
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _isBioExpanded
                        ? (LocaleService().isHindi ? 'कम पढ़ें ∧' : 'Read Less ∧')
                        : (LocaleService().isHindi ? 'और पढ़ें ∨' : 'Read More ∨'),
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFB45309),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForExpertise(String label) {
    final l = label.toLowerCase();
    if (l.contains('kundli') || l.contains('कुंडली') || l.contains('dashamsha') || l.contains('दशमांश')) {
      return Icons.auto_stories_rounded;
    }
    if (l.contains('marriage') || l.contains('विवाह') || l.contains('love') || l.contains('प्रेम')) {
      return Icons.favorite_border_rounded;
    }
    if (l.contains('career') || l.contains('करियर') || l.contains('business') || l.contains('व्यापार')) {
      return Icons.work_outline_rounded;
    }
    if (l.contains('health') || l.contains('स्वास्थ्य') || l.contains('stress') || l.contains('तनाव') || l.contains('psych')) {
      return Icons.local_hospital_outlined;
    }
    if (l.contains('wealth') || l.contains('धन') || l.contains('finance') || l.contains('आर्थिक')) {
      return Icons.account_balance_wallet_outlined;
    }
    if (l.contains('gem') || l.contains('रत्न')) {
      return Icons.diamond_outlined;
    }
    return Icons.spa_rounded;
  }

  /// Section: Expertise Badges Card
  Widget _buildExpertiseSection(Map<String, dynamic> astro) {
    final isHi = LocaleService().isHindi;
    final rawSpecOrig = (astro['specialties'] ?? astro['specialities'])?.toString().trim() ?? '';
    final gtSpec = isHi ? (GoogleTranslateService().getCached(rawSpecOrig) ?? '') : '';
    final rawSpec = (isHi
            ? (astro['specialities_hi']?.toString().trim().isNotEmpty == true
                ? astro['specialities_hi']
                : (gtSpec.isNotEmpty ? gtSpec : astro['specialties']))
            : (astro['specialties'] ?? astro['specialities']))
        ?.toString()
        .trim() ?? '';

    final parsedSpecs = rawSpec
        .split(RegExp(r'[,•|]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final chips = parsedSpecs.isNotEmpty
        ? parsedSpecs.map((s) => {'label': s, 'icon': _iconForExpertise(s)}).toList()
        : [
            {'label': isHi ? 'वैदिक ज्योतिष' : 'Vedic Astrology', 'icon': Icons.spa_rounded},
            {'label': isHi ? 'कुंडली विश्लेषण' : 'Kundli Analysis', 'icon': Icons.auto_stories_rounded},
            {'label': isHi ? 'विवाह' : 'Marriage', 'icon': Icons.favorite_border_rounded},
            {'label': isHi ? 'करियर' : 'Career', 'icon': Icons.work_outline_rounded},
            {'label': isHi ? 'स्वास्थ्य' : 'Health', 'icon': Icons.local_hospital_outlined},
            {'label': isHi ? 'धन व समृद्धि' : 'Wealth & Prosperity', 'icon': Icons.account_balance_wallet_outlined},
            {'label': isHi ? 'रत्न विज्ञान' : 'Gemstones', 'icon': Icons.diamond_outlined},
          ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE4D4), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isHi ? 'विशेषज्ञता' : 'Expertise',
            style: TextStyle(fontFamily: 'Headway', 
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF4A1005),
            ),
          ),
          const SizedBox(height: 12),

          // Expertise Badges
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: chips.map((e) => _buildExpertiseChip(e)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildExpertiseChip(Map<String, dynamic> e) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(e['icon'] as IconData, size: 14, color: const Color(0xFF8B1E1E)),
          const SizedBox(width: 5),
          Text(
            e['label'] as String,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF4A3830),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilitySection(Map<String, dynamic> astro) {
    final isHi = LocaleService().isHindi;
    final isOnline = astro['isOnline'] == true || astro['is_online'] == 1 || astro['is_online'] == true;
    final rawHours = (astro['working_hours'] ?? '24x7 Available').toString().trim();
    final hours = isHi
        ? (rawHours.toLowerCase().contains('24') ? '24x7 उपलब्ध' : rawHours)
        : rawHours;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE4D4), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isHi ? 'उपलब्धता व समय' : 'Availability & Timings',
            style: const TextStyle(
              fontFamily: 'Headway',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF4A1005),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.circle,
                size: 10,
                color: isOnline ? const Color(0xFF16A34A) : const Color(0xFF9CA3AF),
              ),
              const SizedBox(width: 8),
              Text(
                isOnline
                    ? (isHi ? 'अभी परामर्श के लिए ऑनलाइन' : 'Currently Online for Consultation')
                    : (isHi ? 'अभी ऑफलाइन' : 'Currently Offline'),
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isOnline ? const Color(0xFF15803D) : const Color(0xFF6B7280),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.access_time_rounded, size: 15, color: Color(0xFF8B1E1E)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${isHi ? 'परामर्श समय: ' : 'Working Hours: '}$hours',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF5A4E46),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
