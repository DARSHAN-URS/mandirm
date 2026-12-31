import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/entity_localizer.dart';
import '../../../core/l10n/google_translate_service.dart';
import '../../../core/l10n/locale_service.dart';
import '../../bookings/screens/bookings_screen.dart';
import '../../common/widgets/mandirm_header.dart';
import '../../common/widgets/faq_section.dart';
import '../../common/widgets/app_image.dart';
import '../widgets/sankalp_booking_modal.dart';

class PujaDetailScreen extends StatefulWidget {
  final Map<String, dynamic>? puja;

  const PujaDetailScreen({super.key, this.puja});

  @override
  State<PujaDetailScreen> createState() => _PujaDetailScreenState();
}

class _PujaDetailScreenState extends State<PujaDetailScreen> {
  int _selectedNavTab = 0; // 0: About, 1: Benefits, 2: Process, 3: Packages, 4: FAQs
  int _selectedPackageIndex = 0;
  final ScrollController _scrollController = ScrollController();

  // Active Countdown Timer
  late Timer _timer;
  int _totalSeconds = (1 * 86400) + (16 * 3600) + (34 * 60) + 35;

  List<String> get _navTabs {
    final isHi = LocaleService().isHindi;
    return isHi
        ? ['विवरण', 'लाभ', 'प्रक्रिया', 'पैकेज', 'प्रश्न-उत्तर']
        : ['About', 'Benefits', 'Process', 'Packages', 'FAQs'];
  }

  bool get _isHi => LocaleService().isHindi;

  String get _pujaTitle {
    final p = widget.puja;
    if (p == null) return _isHi ? 'वैदिक पूजा अनुष्ठान' : 'Vedic Puja Ritual';
    final loc = EntityLocalizer.localizePuja(p, _isHi);
    return loc['title']?.toString() ?? (_isHi ? 'वैदिक पूजा अनुष्ठान' : 'Vedic Puja Ritual');
  }

  String get _pujaSubtitle {
    final p = widget.puja;
    if (p == null) {
      return _isHi
          ? 'पवित्र तीर्थ पुरोहितों द्वारा संपन्न वैदिक विधि'
          : 'Vedic sacred ceremony conducted strictly according to Shastras by verified temple priests.';
    }
    final loc = EntityLocalizer.localizePuja(p, _isHi);
    return loc['subtitle']?.toString() ??
        (_isHi
            ? 'पवित्र तीर्थ पुरोहितों द्वारा संपन्न वैदिक विधि'
            : 'Vedic sacred ceremony conducted strictly according to Shastras by verified temple priests.');
  }

  String get _pujaMandir {
    final p = widget.puja;
    if (p == null) return _isHi ? 'पवित्र तीर्थ धाम' : 'Sacred Temple Sanctum';
    final loc = EntityLocalizer.localizePuja(p, _isHi);
    return loc['mandir']?.toString() ?? (_isHi ? 'पवित्र तीर्थ धाम' : 'Sacred Temple Sanctum');
  }

  String get _pujaDate {
    final p = widget.puja;
    if (_isHi && p != null && p['date_hi'] != null) {
      return p['date_hi'].toString();
    }
    return p?['date']?.toString() ?? (_isHi ? 'दैनिक शुभ मुहूर्त' : 'Upcoming Auspicious Muhurat');
  }

  int _pkgPrice(String key, int fallback) {
    final p = widget.puja;
    final pkgMap = p?['package_prices'];
    if (pkgMap is Map) {
      final v = num.tryParse(pkgMap[key]?.toString() ?? '');
      if (v != null && v > 0) return v.toInt();
    }
    final base = num.tryParse(p?['numericPrice']?.toString() ?? '')?.toInt();
    if (key == 'individual' && base != null && base > 0) return base;
    return fallback;
  }

  List<Map<String, dynamic>> get _packages {
    final base = num.tryParse(widget.puja?['numericPrice']?.toString() ?? '')?.toInt() ?? 851;
    final vip = num.tryParse(widget.puja?['vip_price']?.toString() ?? '')?.toInt();
    final p1 = _pkgPrice('individual', base);
    final p2 = _pkgPrice('partner', p1 > 851 ? (p1 * 1.4).round() : 1251);
    final p3 = _pkgPrice('family', vip ?? (p1 > 851 ? (p1 * 2.0).round() : 2001));
    final p4 = _pkgPrice('joint_family', vip != null ? (vip * 1.3).round() : (p1 > 851 ? (p1 * 2.8).round() : 3001));

    return [
    {
      'id': 'individual',
      'title': 'Individual Puja',
      'title_hi': 'व्यक्तिगत पूजा (1 व्यक्ति)',
      'subtitle': 'Package for 1 Person',
      'subtitle_hi': '1 व्यक्ति के लिए पैकेज',
      'price': '₹$p1',
      'numericPrice': p1,
      'accentColor': 0xFFE67E22,
      'imageAsset': AppConstants.pkgBasicAsset,
      'features': [
        'Pandit Ji will call out your name and gotra during the puja sankalp, along with the names of other puja participants.',
        'Opt for additional offerings like Vastra Seva, Anna Seva, Gau Seva, or Deep Daan to be done in your name.',
        'Upon completion, a video of your puja and offering will be shared with you on your registered WhatsApp number or can be found in your booking history within 3-4 days.',
        'After the completion of the puja, a Divine Aashirwad Box containing items such as Gangajal, Sacred Thread, etc., sourced from revered Tirth sites, will be sent to your address.',
      ],
      'features_hi': [
        'पूजा संकल्प के दौरान पंडित जी अन्य प्रतिभागियों के नामों के साथ आपका नाम और गोत्र सस्वर उच्चारित करेंगे।',
        'आप अपने नाम से वस्त्र सेवा, अन्न सेवा, गौ सेवा या दीप दान जैसे अतिरिक्त चढ़ावे भी चुन सकते हैं।',
        'अनुष्ठान पूर्ण होने पर आपकी पूजा और अर्पण का वीडियो 3-4 दिनों के भीतर आपके पंजीकृत व्हाट्सएप नंबर या बुकिंग इतिहास में साझा किया जाएगा।',
        'पूजा संपन्न होने के बाद, पावन तीर्थ स्थलों से प्राप्त गंगाजल, पवित्र रक्षा सूत्र आदि युक्त दिव्य आशीर्वाद बॉक्स आपके पते पर भेजा जाएगा।',
      ],
    },
    {
      'id': 'partner',
      'title': 'Partner Puja',
      'title_hi': 'युगल / पार्टनर पूजा (2 व्यक्ति)',
      'subtitle': 'Package for 2 People',
      'subtitle_hi': '2 व्यक्तियों के लिए पैकेज',
      'price': '₹$p2',
      'numericPrice': p2,
      'accentColor': 0xFF1565C0,
      'imageAsset': AppConstants.pkgSpecialAsset,
      'features': [
        'Pandit ji will call out name and gotra of karta and 2 of ancestors during the puja sankalp, alongwith the names of other participants. Add the names of upto 2 ancestors in the specified field in booking page.',
        'Opt for additional offerings like Vastra Seva, Anna Seva, Gau Seva, or Deep Daan to be done in your name.',
        'Upon completion, a video of your puja and offering will be shared with you on your registered WhatsApp number or can be found in your booking history within 3-4 days.',
        'After the completion of the puja, a Divine Aashirwad Box containing items such as Gangajal, Sacred Thread, etc., sourced from revered Tirth sites, will be sent to your address.',
      ],
      'features_hi': [
        'पूजा संकल्प के दौरान पंडित जी कर्ता और 2 पूर्वजों के नाम व गोत्र का उच्चारण अन्य प्रतिभागियों के साथ करेंगे। बुकिंग पृष्ठ पर निर्दिष्ट स्थान में अधिकतम 2 नाम जोड़ें।',
        'आप अपने नाम से वस्त्र सेवा, अन्न सेवा, गौ सेवा या दीप दान जैसे अतिरिक्त चढ़ावे भी चुन सकते हैं।',
        'अनुष्ठान पूर्ण होने पर आपकी पूजा और अर्पण का वीडियो 3-4 दिनों के भीतर आपके पंजीकृत व्हाट्सएप नंबर या बुकिंग इतिहास में साझा किया जाएगा।',
        'पूजा संपन्न होने के बाद, पावन तीर्थ स्थलों से प्राप्त गंगाजल, पवित्र रक्षा सूत्र आदि युक्त दिव्य आशीर्वाद बॉक्स आपके पते पर भेजा जाएगा।',
      ],
    },
    {
      'id': 'family_bhog',
      'title': 'Family Puja + Bhog',
      'title_hi': 'पारिवारिक पूजा + भोग (4 व्यक्ति तक)',
      'subtitle': 'Package for upto 4 People',
      'subtitle_hi': '4 व्यक्तियों तक के लिए पैकेज',
      'price': '₹$p3',
      'numericPrice': p3,
      'accentColor': 0xFFD84315,
      'imageAsset': AppConstants.pkgCompleteAsset,
      'features': [
        'Our temple Pandit Ji recommends the Family Package as the sacred puja at Vishram Ghat invokes the combined blessings of Lord Vishnu and Maa Lakshmi, helping bring harmony, prosperity, and divine protection to the entire family.',
        'With dedicated mantra chanting and sacred offerings, this ritual helps remove obstacles, strengthen financial stability, and bless the household with peace, abundance, and auspicious growth.',
      ],
      'features_hi': [
        'हमारे मंदिर के पंडित जी पारिवारिक पैकेज की अनुशंसा करते हैं क्योंकि विश्राम घाट पर यह पवित्र पूजा भगवान विष्णु और मां लक्ष्मी का संयुक्त आशीर्वाद प्रदान करती है, जिससे पूरे परिवार में सद्भाव, समृद्धि और दिव्य सुरक्षा आती है।',
        'समर्पित मंत्रोच्चार और पावन अर्पण के साथ, यह अनुष्ठान बाधाओं को दूर करने, आर्थिक स्थिरता बढ़ाने और घर में शांति, संपन्नता व शुभ उन्नति का आशीर्वाद देने में सहायक है।',
      ],
    },
    {
      'id': 'joint_family_bhog',
      'title': 'Joint Family Puja + Bhog',
      'title_hi': 'संयुक्त परिवार पूजा + भोग (6 व्यक्ति तक)',
      'subtitle': 'Package for upto 6 People',
      'subtitle_hi': '6 व्यक्तियों तक के लिए पैकेज',
      'price': '₹$p4',
      'numericPrice': p4,
      'accentColor': 0xFF4A148C,
      'imageAsset': AppConstants.pkgJointFamilyAsset,
      'features': [
        'Pandit Ji will call out 6 names and the gotra of your family during the puja sankalp, along with the names of other puja participants.',
        'Bhog consisting of fruits, sweets, and dry fruits will be offered to Lord Shiva and Parvati at Triyuginarayan Temple.',
        'Opt for additional offerings like Vastra Seva, Anna Seva, Gau Seva, or Deep Daan to be done in your name.',
        'Upon completion, a video of your puja and offering will be shared with you on your registered WhatsApp number or can be found in your booking history within 3-4 days.',
      ],
      'features_hi': [
        'पूजा संकल्प के दौरान पंडित जी अन्य प्रतिभागियों के साथ आपके परिवार के 6 सदस्यों के नाम और गोत्र का सस्वर उच्चारण करेंगे।',
        'त्रियुगीनारायण मंदिर में भगवान शिव और माता पार्वती को फल, मिठाई और सूखे मेवों का पावन भोग अर्पित किया जाएगा।',
        'आप अपने नाम से वस्त्र सेवा, अन्न सेवा, गौ सेवा या दीप दान जैसे अतिरिक्त चढ़ावे भी चुन सकते हैं।',
        'अनुष्ठान पूर्ण होने पर आपकी पूजा और अर्पण का वीडियो 3-4 दिनों के भीतर आपके पंजीकृत व्हाट्सएप नंबर या बुकिंग इतिहास में साझा किया जाएगा।',
      ],
    },
  ];
  }

  bool get _isDone {
    if (widget.puja?['is_done'] == true) return true;
    final raw = widget.puja?['puja_date']?.toString().trim() ?? '';
    if (raw.isEmpty) return false;
    final dt = DateTime.tryParse(raw);
    if (dt == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(dt.year, dt.month, dt.day).isBefore(today);
  }

  @override
  void initState() {
    super.initState();
    GoogleTranslateService().version.addListener(_onTranslationUpdate);
    final rawDate = widget.puja?['puja_date']?.toString().trim() ?? '';
    final dt = rawDate.isNotEmpty ? DateTime.tryParse(rawDate) : null;
    if (dt != null) {
      final target = DateTime(dt.year, dt.month, dt.day, 23, 59, 59);
      final diff = target.difference(DateTime.now()).inSeconds;
      _totalSeconds = diff > 0 ? diff : 0;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_totalSeconds > 0 && mounted) {
        setState(() {
          _totalSeconds--;
        });
      }
    });
  }

  void _onTranslationUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    GoogleTranslateService().version.removeListener(_onTranslationUpdate);
    _timer.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _openBookingModal(Map<String, dynamic> package) {
    final pujaData = Map<String, dynamic>.from(widget.puja ?? {
      'title': 'Vedic Puja Ritual',
      'mandir': 'Sacred Temple Sanctum',
      'date': 'Upcoming Auspicious Muhurat',
      'price': package['price'],
    });

    pujaData['price'] = package['price'];
    pujaData['numericPrice'] = package['numericPrice'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SankalpBookingModal(
        puja: pujaData,
        onSuccess: () {
          Navigator.pop(ctx);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookingsScreen(
                onBrowsePujas: () => Navigator.pop(context),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _pujaTitle;
    final subtitle = _pujaSubtitle;
    final date = _pujaDate;

    // Calculate countdown breakdown
    final days = (_totalSeconds ~/ 86400).toString().padLeft(2, '0');
    final hours = ((_totalSeconds % 86400) ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((_totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (_totalSeconds % 60).toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F2),
      body: Column(
        children: [
          // 1. Unified Fixed Top Mandirm Header
          MandirmHeader(
            showBackButton: true,
            trailing: IconButton(
              icon: const Icon(Icons.search_rounded,
                  color: Color(0xFF2C2420), size: 22),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Search in Puja Details'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ),

          // 2. Scrollable Body Content
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Banner Card
                  _buildHeroBanner(),

                  const SizedBox(height: 16),

                  // Main Puja Title
                  Text(
                    title,
                    style: TextStyle(fontFamily: 'Headway', 
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF4A1005),
                      height: 1.25,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Subtitle
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF5A4E46),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Date & Time Box
                  _buildDateTimeBox(date),

                  const SizedBox(height: 14),

                  // Countdown Timer Bar or Completed Banner
                  if (_isDone)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF10B981), width: 1.2),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF047857), size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _isHi
                                  ? 'यह पावन पूजा सफलतापूर्वक संपन्न हो चुकी है।'
                                  : 'This sacred puja has been completed.',
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF065F46),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    _buildCountdownBar(days, hours, minutes, seconds),

                  const SizedBox(height: 14),

                  // Horizontal Nav Tabs (About, Benefits, Process, Packages, FAQs)
                  _buildNavTabs(),

                  const SizedBox(height: 18),

                  // Tab View Content based on selected tab
                  if (_selectedNavTab == 0 || _selectedNavTab == 1) ...[
                    // About This Puja Section
                    _buildAboutSection(),

                    const SizedBox(height: 20),

                    // Key Benefits Section
                    _buildKeyBenefitsSection(),

                    const SizedBox(height: 20),
                  ],

                  if (_selectedNavTab == 2) ...[
                    // Process Section
                    _buildProcessSection(),
                    const SizedBox(height: 20),
                  ],

                  if (_selectedNavTab == 4) ...[
                    // FAQs Section
                    _buildFaqSection(),
                    const SizedBox(height: 20),
                  ],

                  // Puja Packages Section
                  _buildPackagesSection(),
                ],
              ),
            ),
          ),
        ],
      ),

      // 3. Sticky Bottom Bar: "Select Puja Package →"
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
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _isDone
                ? null
                : () {
                    _openBookingModal(_packages[_selectedPackageIndex]);
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: _isDone ? const Color(0xFF9CA3AF) : const Color(0xFF8B1E1E),
              disabledBackgroundColor: const Color(0xFF9CA3AF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              elevation: _isDone ? 0 : 2,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _isDone ? Icons.check_circle_outline_rounded : Icons.calendar_month_outlined,
                  color: Colors.white,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Text(
                  _isDone
                      ? (LocaleService().isHindi ? 'पूजा संपन्न' : 'Puja Done')
                      : (LocaleService().isHindi ? 'पूजा पैकेज चुनें' : 'Select Puja Package'),
                  style: GoogleFonts.poppins(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
                if (!_isDone) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_rounded,
                      color: Colors.white, size: 17),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Hero Banner Card at the top of the details page
  Widget _buildHeroBanner() {
    final rawImg = (widget.puja?['image_url'] ?? widget.puja?['imageAsset'] ?? '')
        .toString()
        .trim();
    final resolvedUrl = rawImg.startsWith('http://') || rawImg.startsWith('https://')
        ? rawImg
        : (rawImg.startsWith('/images/')
            ? 'https://mandirm.in$rawImg'
            : null);
    final fallbackAsset = rawImg.startsWith('assets/')
        ? rawImg
        : AppConstants.pujaDetailBannerAsset;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE4D4), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Dynamic Puja-specific banner visual
            AppImage(
              imageUrl: resolvedUrl,
              assetPath: fallbackAsset,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 210,
              errorWidget: AppImage.asset(
                AppConstants.pujaHeroBgAsset,
                fit: BoxFit.cover,
                width: double.infinity,
                height: 210,
              ),
            ),

            // Subtle bottom gradient + "Book Now →" pill
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 24, 14, 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.65),
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _isDone
                          ? null
                          : () {
                              _openBookingModal(_packages[_selectedPackageIndex]);
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: _isDone ? const Color(0xFF047857) : const Color(0xFF8B1E1E),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _isDone
                              ? (_isHi ? '✓ पूजा संपन्न' : '✓ Puja Done')
                              : (_isHi ? 'अभी बुक करें →' : 'Book Now →'),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${_packages[0]['price']} ${_isHi ? 'से शुरू' : 'onwards'}',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF7A0C16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Date & Time Box with side-by-side columns
  Widget _buildDateTimeBox(String date) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEFE4D2), width: 1.1),
      ),
      child: Row(
        children: [
          // Left: Place & Date
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined,
                    color: Color(0xFF8B1E1E), size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _pujaMandir,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF231E1B),
                        ),
                      ),
                      Text(
                        (widget.puja?['puja_date']?.toString().trim().isNotEmpty ?? false)
                            ? date
                            : (_isHi ? 'पवित्र पूजा स्थल' : 'Sacred Place'),
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF6B6560),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Divider
          Container(
            height: 34,
            width: 1,
            color: const Color(0xFFE5DDD0),
            margin: const EdgeInsets.symmetric(horizontal: 10),
          ),

          // Right: Clock Time & Duration
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.access_time_rounded,
                    color: Color(0xFF8B1E1E), size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LocaleService().isHindi ? 'प्रातः 7:00 बजे से' : '7:00 AM onwards',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF231E1B),
                        ),
                      ),
                      Text(
                        LocaleService().isHindi ? '(अवधि: 2-3 घंटे)' : '(Duration 2-3 Hours)',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF6B6560),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Live Countdown Timer Bar
  Widget _buildCountdownBar(
      String days, String hours, String minutes, String seconds) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFB91C1C), Color(0xFF7A0C16)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33B91C1C),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.timer_outlined, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                LocaleService().isHindi ? 'बुकिंग समाप्त होगी' : 'Booking closes in',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),

          // 4 Countdown Units (Days, Hrs, Min, Sec)
          Row(
            children: [
              _buildCountdownUnit(days, LocaleService().isHindi ? 'दिन' : 'Days'),
              const SizedBox(width: 6),
              _buildCountdownUnit(hours, LocaleService().isHindi ? 'घंटे' : 'Hrs'),
              const SizedBox(width: 6),
              _buildCountdownUnit(minutes, LocaleService().isHindi ? 'मिनट' : 'Min'),
              const SizedBox(width: 6),
              _buildCountdownUnit(seconds, LocaleService().isHindi ? 'सेकंड' : 'Sec'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCountdownUnit(String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Center(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF8B1E1E),
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 9,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }

  /// Horizontal Tab Pills: About, Benefits, Process, Packages, FAQs
  Widget _buildNavTabs() {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _navTabs.length,
        itemBuilder: (context, i) {
          final tab = _navTabs[i];
          final isSelected = _selectedNavTab == i;

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                setState(() => _selectedNavTab = i);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF8B1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF8B1E1E)
                        : const Color(0xFFE5DDD0),
                    width: 1.1,
                  ),
                ),
                child: Text(
                  tab,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? Colors.white : const Color(0xFF4A3E38),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Section: About This Puja
  Widget _buildAboutSection() {
    final rawAboutImg = (widget.puja?['about_image_url'] ?? widget.puja?['image_url'] ?? '').toString().trim();
    final aboutImgUrl = rawAboutImg.startsWith('/') ? 'https://mandirm.in$rawAboutImg' : rawAboutImg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          LocaleService().isHindi ? 'इस पूजा के बारे में' : 'About This Puja',
          style: TextStyle(fontFamily: 'Headway', 
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF4A1005),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                _pujaSubtitle,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF5A4E46),
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AppImage(
                imageUrl: aboutImgUrl.isNotEmpty ? aboutImgUrl : null,
                assetPath: AppConstants.pujaAboutThumbAsset,
                width: 90,
                height: 70,
                fit: BoxFit.cover,
                errorWidget: Container(
                  width: 90,
                  height: 70,
                  color: const Color(0xFFFBEBC7),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  IconData _benefitIconFor(String text, int index) {
    final l = text.toLowerCase();
    if (l.contains('pitru') || l.contains('dosh') || l.contains('family') || l.contains('पितृ') || l.contains('दोष')) {
      return Icons.people_rounded;
    }
    if (l.contains('peace') || l.contains('health') || l.contains('love') || l.contains('शांति') || l.contains('स्वास्थ्य')) {
      return Icons.favorite_rounded;
    }
    if (l.contains('wealth') || l.contains('financial') || l.contains('money') || l.contains('आर्थिक') || l.contains('धन')) {
      return Icons.account_balance_wallet_rounded;
    }
    if (l.contains('success') || l.contains('career') || l.contains('victory') || l.contains('सफलता') || l.contains('विजय')) {
      return Icons.trending_up_rounded;
    }
    const fallbacks = [
      Icons.people_rounded,
      Icons.favorite_rounded,
      Icons.account_balance_wallet_rounded,
      Icons.trending_up_rounded,
    ];
    return fallbacks[index % fallbacks.length];
  }

  /// Section: Key Benefits (4 Cards in a row)
  Widget _buildKeyBenefitsSection() {
    final isHi = LocaleService().isHindi;
    final rawBenefitsEn = widget.puja?['benefits']?.toString().trim() ?? '';
    final rawBenefitsHi = widget.puja?['benefits_hi']?.toString().trim() ?? '';
    final rawSource = isHi
        ? (rawBenefitsHi.isNotEmpty
            ? rawBenefitsHi
            : (rawBenefitsEn.isNotEmpty ? GoogleTranslateService().translateOrQueue(rawBenefitsEn) : ''))
        : rawBenefitsEn;

    final parsed = rawSource
        .split(RegExp(r'[,•\n;]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .take(4)
        .toList();

    final benefits = parsed.isNotEmpty
        ? List.generate(
            parsed.length,
            (i) => {
              'icon': _benefitIconFor(parsed[i], i),
              'title': parsed[i],
            },
          )
        : [
            {
              'icon': Icons.people_rounded,
              'title': isHi ? 'पितृ दोष से\nमुक्ति' : 'Relief from\nPitru Dosh',
            },
            {
              'icon': Icons.favorite_rounded,
              'title': isHi ? 'परिवार में\nशांति व समृद्धि' : 'Peace &\nProsperity in Family',
            },
            {
              'icon': Icons.account_balance_wallet_rounded,
              'title': isHi ? 'आर्थिक\nस्थिरता' : 'Financial\nStability',
            },
            {
              'icon': Icons.trending_up_rounded,
              'title': isHi ? 'सभी कार्यों में\nसफलता' : 'Success in\nAll Endeavors',
            },
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isHi ? 'मुख्य लाभ' : 'Key Benefits',
          style: TextStyle(fontFamily: 'Headway', 
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF4A1005),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: benefits.map((b) {
            return Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFEFE4D2), width: 1.1),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Icon(b['icon'] as IconData,
                        color: const Color(0xFF8B1E1E), size: 22),
                    const SizedBox(height: 6),
                    Text(
                      b['title'] as String,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF332D29),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Section: Vedic Process (Shown on Process tab)
  Widget _buildProcessSection() {
    final isHi = LocaleService().isHindi;
    final steps = isHi
        ? [
            '1. भक्त संकल्प: तीर्थ पुरोहित द्वारा आपके नाम, गोत्र व मनोकामना का उच्चारण।',
            '2. पवित्र तर्पण एवं अभिषेक: पावन नदी व मंदिर गर्भगृह में शास्त्रोक्त अनुष्ठान।',
            '3. वैदिक हवन एवं आहुतियाँ: तीन विद्वान आचार्यों द्वारा शुभ मंत्रों का जाप।',
            '4. अभिमंत्रित प्रसाद प्रेषण: पवित्र गंगाजल, भस्म व सूखे मेवे आपके घर भेजे जाएंगे।',
          ]
        : [
            '1. Devotee Sankalp: Tirtha priest recites your name, Gotra & wishes.',
            '2. Holy Tarpan & Pind Daan: Ritual performed on the banks of holy river.',
            '3. Sacred Homa & Ahutis: Auspicious Vedic mantras chanted by 3 priests.',
            '4. Consecrated Prasad Dispatch: Holy Gangajal & dry fruits sent to your home.',
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isHi ? 'पूजा विधि एवं प्रक्रिया' : 'Puja Process & Rituals',
          style: TextStyle(fontFamily: 'Headway', 
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF4A1005),
          ),
        ),
        const SizedBox(height: 8),
        ...steps.map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: Color(0xFF8B1E1E), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s,
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: const Color(0xFF4A3E38)),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  /// Section: FAQs (Shown on FAQs tab) — loads from backend API with built-in fallback
  Widget _buildFaqSection() {
    final pujaId = widget.puja?['id'] as String?;
    return FaqSection(
      serviceType: 'puja',
      serviceId: pujaId,
    );
  }

  /// Section: Puja Packages (Interactive 4-tier selector matching screenshots)
  Widget _buildPackagesSection() {
    final isHi = LocaleService().isHindi;
    final selectedPkg = _packages[_selectedPackageIndex];
    final accentColor = Color(selectedPkg['accentColor'] as int);
    final selectedFeatures = isHi
        ? (selectedPkg['features_hi'] as List<dynamic>)
        : (selectedPkg['features'] as List<dynamic>);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isHi ? 'अपना पूजा पैकेज चुनें' : 'Select your puja package',
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF231E1B),
          ),
        ),
        const SizedBox(height: 12),

        // Top 4 Package Cards Row
        Row(
          children: List.generate(_packages.length, (idx) {
            final pkg = _packages[idx];
            final isSelected = idx == _selectedPackageIndex;
            final pkgColor = Color(pkg['accentColor'] as int);

            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedPackageIndex = idx),
                child: Container(
                  margin: EdgeInsets.only(right: idx < _packages.length - 1 ? 8 : 0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? pkgColor : const Color(0xFFE5DDD0),
                      width: isSelected ? 1.8 : 1.0,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: pkgColor.withAlpha(35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                            child: AspectRatio(
                              aspectRatio: 989 / 1186,
                              child: AppImage.asset(
                                pkg['imageAsset'] as String,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                                errorWidget: Container(
                                  color: const Color(0xFFFBEBC7),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 5,
                            right: 5,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected ? const Color(0xFF2E7D32) : Colors.white.withAlpha(220),
                                border: Border.all(
                                  color: isSelected ? const Color(0xFF2E7D32) : Colors.grey.shade400,
                                ),
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: isSelected ? pkgColor : pkgColor.withAlpha(20),
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          pkg['price'] as String,
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : pkgColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 14),

        // Selected Package Detail Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accentColor.withAlpha(140), width: 1.3),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accentColor.withAlpha(24),
                Colors.white,
                Colors.white,
              ],
            ),
          ),
          child: Column(
            children: [
              Text(
                (isHi ? selectedPkg['title_hi'] : selectedPkg['title']) as String,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                (isHi ? selectedPkg['subtitle_hi'] : selectedPkg['subtitle']) as String,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const Divider(height: 20),
              ...selectedFeatures.map((feat) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Icon(Icons.radio_button_checked, size: 12, color: accentColor),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          feat.toString(),
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            color: const Color(0xFF2B2623),
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0E9F58),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => _openBookingModal(selectedPkg),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isHi ? 'अभी बुक करें' : 'Book Now',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
