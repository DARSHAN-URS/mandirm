import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/l10n/entity_localizer.dart';
import '../../../core/l10n/google_translate_service.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../services/api_service.dart';
import '../../../services/devotee_data_service.dart';
import '../../astrologers/widgets/astrologer_consultation_modals.dart';
import '../../astrologers/widgets/devotee_birth_details_sheet.dart';
import '../../common/widgets/app_image.dart';
import '../../common/widgets/mandirm_header.dart';
import '../../puja/widgets/sankalp_booking_modal.dart';

/// Verified Vedic Pandit Finder & Ritual Booking Screen
class FindPanditScreen extends StatefulWidget {
  const FindPanditScreen({super.key});

  @override
  State<FindPanditScreen> createState() => _FindPanditScreenState();
}

class _FindPanditScreenState extends State<FindPanditScreen> {
  static const Color _primaryMaroon = Color(0xFF7A0C16);
  static const Color _warmCreamBg = Color(0xFFFFFDF8);
  static const Color _cardBorder = Color(0xFFEDE4D4);
  static const Color _darkCharcoal = Color(0xFF2C2420);
  static const Color _saffronGold = Color(0xFFD97706);

  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _pandits = [];
  bool _loading = true;
  String _selectedCity = 'all';
  String _selectedRitual = 'all';
  String _searchQuery = '';

  final List<Map<String, String>> _cities = const [
    {'key': 'all', 'hi': 'सभी स्थान', 'en': 'All Cities'},
    {'key': 'काशी', 'hi': 'काशी (वाराणसी)', 'en': 'Kashi (Varanasi)'},
    {'key': 'उज्जैन', 'hi': 'उज्जैन', 'en': 'Ujjain'},
    {'key': 'हरिद्वार', 'hi': 'हरिद्वार', 'en': 'Haridwar'},
    {'key': 'अयोध्या', 'hi': 'अयोध्या', 'en': 'Ayodhya'},
    {'key': 'मथुरा', 'hi': 'मथुरा-वृन्दावन', 'en': 'Mathura-Vrindavan'},
    {'key': 'बेंगलुरु', 'hi': 'बेंगलुरु', 'en': 'Bengaluru'},
  ];

  final List<Map<String, String>> _rituals = const [
    {'key': 'all', 'hi': 'सभी पूजाएं', 'en': 'All Pujas'},
    {'key': 'गृह प्रवेश', 'hi': 'गृह प्रवेश', 'en': 'Griha Pravesh'},
    {'key': 'सत्यनारायण', 'hi': 'सत्यनारायण कथा', 'en': 'Satyanarayan Katha'},
    {'key': 'रुद्राभिषेक', 'hi': 'रुद्राभिषेक', 'en': 'Rudrabhishek'},
    {'key': 'महामृत्युंजय', 'hi': 'महामृत्युंजय जाप', 'en': 'Maha Mrityunjaya'},
    {'key': 'कालसर्प', 'hi': 'कालसर्प दोष', 'en': 'Kaal Sarp Dosha'},
    {'key': 'नवग्रह', 'hi': 'नवग्रह शांति', 'en': 'Navgraha Shanti'},
    {'key': 'वास्तु', 'hi': 'वास्तु शांति', 'en': 'Vastu Shanti'},
  ];

  @override
  void initState() {
    super.initState();
    GoogleTranslateService().version.addListener(_onTranslationUpdate);
    _loadPandits();
  }

  void _onTranslationUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    GoogleTranslateService().version.removeListener(_onTranslationUpdate);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPandits() async {
    setState(() => _loading = true);
    try {
      final raw = await ApiService().getAstrologers(limit: 100);
      final mapped = raw.map((a) {
        final bio = (a['bio'] ?? '').toString();
        String city = 'हरिद्वार, उत्तराखण्ड';
        String cityEn = 'Haridwar, Uttarakhand';
        String temple = 'हर की पौड़ी तीर्थ प्रकोष्ठ';
        String templeEn = 'Har Ki Pauri Tirth Sangh';
        String veda = 'ऋग्वेद परंपरा';
        String vedaEn = 'Rigveda Tradition';

        try {
          if (bio.trim().startsWith('{')) {
            final parsed = jsonDecode(bio);
            if (parsed is Map) {
              if (parsed['city'] != null) {
                city = parsed['city'].toString();
                cityEn = parsed['city'].toString();
              }
              if (parsed['temple'] != null) {
                temple = parsed['temple'].toString();
                templeEn = parsed['temple'].toString();
              }
              if (parsed['veda'] != null) {
                veda = parsed['veda'].toString();
                vedaEn = parsed['veda'].toString();
              }
            }
          }
        } catch (_) {}

        if (bio.contains('Varanasi') || bio.contains('काशी')) {
          city = 'काशी (वाराणसी), उत्तर प्रदेश';
          cityEn = 'Kashi (Varanasi), UP';
          temple = 'काशी विश्वनाथ वैदिक प्रकोष्ठ';
          templeEn = 'Kashi Vishwanath Vedic Sangh';
          veda = 'शुक्ल यजुर्वेद';
          vedaEn = 'Shukla Yajurveda';
        } else if (bio.contains('Ujjain') || bio.contains('उज्जैन')) {
          city = 'उज्जैन, मध्य प्रदेश';
          cityEn = 'Ujjain, MP';
          temple = 'महाकालेश्वर ज्योतिर्लिंग प्रकोष्ठ';
          templeEn = 'Mahakaleshwar Jyotirlinga Sangh';
          veda = 'कृष्ण यजुर्वेद';
          vedaEn = 'Krishna Yajurveda';
        } else if (bio.contains('Ayodhya') || bio.contains('अयोध्या')) {
          city = 'अयोध्या, उत्तर प्रदेश';
          cityEn = 'Ayodhya, UP';
          temple = 'श्री राम जन्मभूमि तीर्थ क्षेत्र';
          templeEn = 'Shri Ram Janmabhoomi Sangh';
          veda = 'सामवेद परंपरा';
          vedaEn = 'Samaveda Tradition';
        } else if (bio.contains('Mathura') || bio.contains('मथुरा') || bio.contains('वृन्दावन')) {
          city = 'मथुरा-वृन्दावन, उत्तर प्रदेश';
          cityEn = 'Mathura-Vrindavan, UP';
          temple = 'बांके बिहारी मंदिर प्रकोष्ठ';
          templeEn = 'Banke Bihari Vedic Sangh';
          veda = 'वल्लभ संप्रदाय परंपरा';
          vedaEn = 'Vallabha Sampradaya';
        } else if (bio.contains('Bengaluru') || bio.contains('बेंगलुरु')) {
          city = 'बेंगलुरु, कर्नाटक';
          cityEn = 'Bengaluru, Karnataka';
          temple = 'दक्षिण भारत वैदिक समाज';
          templeEn = 'South India Vedic Samaj';
        }

        final rate = ((a['per_minute_chat_rate'] as num?) ?? 25).toInt();
        final dakshina = rate * 60;

        return {
          ...a,
          'pandit_city_hi': city,
          'pandit_city_en': cityEn,
          'pandit_temple_hi': temple,
          'pandit_temple_en': templeEn,
          'pandit_veda_hi': veda,
          'pandit_veda_en': vedaEn,
          'dakshina_start': dakshina,
        };
      }).toList();

      if (mounted) {
        setState(() {
          _pandits = mapped;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  List<Map<String, dynamic>> get _filteredPandits {
    final q = _searchQuery.trim().toLowerCase();
    return _pandits.where((p) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      final specs = (p['specialities'] ?? '').toString();
      final cityHi = (p['pandit_city_hi'] ?? '').toString();
      final cityEn = (p['pandit_city_en'] ?? '').toString();

      final matchesSearch = q.isEmpty ||
          name.contains(q) ||
          specs.toLowerCase().contains(q) ||
          cityHi.toLowerCase().contains(q) ||
          cityEn.toLowerCase().contains(q);

      final matchesCity = _selectedCity == 'all' ||
          cityHi.contains(_selectedCity) ||
          cityEn.toLowerCase().contains(_selectedCity.toLowerCase());

      final matchesRitual =
          _selectedRitual == 'all' || specs.contains(_selectedRitual);

      return matchesSearch && matchesCity && matchesRitual;
    }).toList();
  }

  void _bookPandit(Map<String, dynamic> pandit, bool isHi) {
    final loc = EntityLocalizer.localizeAstrologer(pandit, isHi);
    final name = loc['name'] ?? pandit['name'] ?? 'Pandit Ji';
    final temple = isHi
        ? (pandit['pandit_temple_hi'] ?? 'वैदिक मंदिर प्रकोष्ठ')
        : (pandit['pandit_temple_en'] ?? 'Vedic Temple Sangh');
    final price = pandit['dakshina_start'] ?? 1500;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SankalpBookingModal(
        puja: {
          'id': pandit['id'] ?? 'pandit_${DateTime.now().millisecondsSinceEpoch}',
          'title': isHi ? '$name - वैदिक पूजा एवं संकल्प' : '$name - Vedic Puja & Sankalp',
          'temple_name': temple,
          'category': isHi ? 'वैदिक अनुष्ठान' : 'Vedic Ritual',
          'price': price,
          'duration_minutes': 60,
          'image_url': pandit['avatar_url'] ?? '',
          'deity': isHi ? 'सर्व देव' : 'Sarva Dev',
        },
        onSuccess: () {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isHi
                    ? '$name जी के साथ आपका पूजा संकल्प बुक हो गया है! 🙏'
                    : 'Vedic Puja Sankalp booked with $name! 🙏',
              ),
              backgroundColor: const Color(0xFF00875A),
            ),
          );
        },
      ),
    );
  }

  Future<void> _consultPandit(Map<String, dynamic> pandit) async {
    final hasDetails = DevoteeDataService().hasBirthDetails;
    if (!hasDetails) {
      final saved = await DevoteeBirthDetailsSheet.show(
        context,
        astrologer: pandit,
      );
      if (saved == null || !mounted) return;
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LiveChatModal(
        astrologer: pandit,
        onFinished: () {},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService().locale,
      builder: (context, currentLocale, _) {
        final isHi = currentLocale == LocaleService.hi;
        final items = _filteredPandits;

        return Scaffold(
          backgroundColor: _warmCreamBg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 1,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _primaryMaroon, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              isHi ? 'पवित्र वैदिक पंडित खोजें' : 'Find Verified Vedic Pandit',
              style: const TextStyle(
                fontFamily: 'Headway',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _primaryMaroon,
              ),
            ),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 12),
                child: LanguageToggleButton(),
              ),
            ],
          ),
          body: Column(
            children: [
              // Search & Filter Header
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isHi
                          ? 'काशी, उज्जैन, हरिद्वार व अयोध्या के सत्यापित वैदिक आचार्यों से घर, मंदिर या लाइव संकल्प पूजा कराएं।'
                          : 'Book verified Vedic scholars from Kashi, Ujjain, Haridwar & Ayodhya for home, temple, or live sankalp rituals.',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        color: Colors.grey.shade700,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Search Bar
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBF8F2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _cardBorder),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        style: GoogleFonts.poppins(fontSize: 13),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search_rounded, color: _primaryMaroon, size: 20),
                          hintText: isHi
                              ? 'पंडित जी का नाम, पूजा या शहर खोजें...'
                              : 'Search by Pandit name, ritual or city...',
                          hintStyle: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade500),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // City Filter Chips
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _cities.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final city = _cities[idx];
                          final selected = _selectedCity == city['key'];
                          return ChoiceChip(
                            label: Text(
                              isHi ? city['hi']! : city['en']!,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                color: selected ? Colors.white : _darkCharcoal,
                              ),
                            ),
                            selected: selected,
                            selectedColor: _primaryMaroon,
                            backgroundColor: const Color(0xFFF9F4EC),
                            side: BorderSide(color: selected ? _primaryMaroon : _cardBorder),
                            onSelected: (_) => setState(() => _selectedCity = city['key']!),
                            visualDensity: VisualDensity.compact,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Ritual Filter Chips
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _rituals.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final ritual = _rituals[idx];
                          final selected = _selectedRitual == ritual['key'];
                          return ChoiceChip(
                            label: Text(
                              isHi ? ritual['hi']! : ritual['en']!,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                color: selected ? Colors.white : _primaryMaroon,
                              ),
                            ),
                            selected: selected,
                            selectedColor: _saffronGold,
                            backgroundColor: const Color(0xFFFFF8ED),
                            side: BorderSide(color: selected ? _saffronGold : const Color(0xFFFFE0B2)),
                            onSelected: (_) => setState(() => _selectedRitual = ritual['key']!),
                            visualDensity: VisualDensity.compact,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1, color: _cardBorder),

              // Pandits List
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: _primaryMaroon),
                      )
                    : items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('🙏', style: TextStyle(fontSize: 40)),
                                  const SizedBox(height: 10),
                                  Text(
                                    isHi
                                        ? 'इस खोज के लिए कोई वैदिक पंडित नहीं मिला।'
                                        : 'No Vedic Pandits matched your filter.',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: _darkCharcoal,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _searchQuery = '';
                                        _selectedCity = 'all';
                                        _selectedRitual = 'all';
                                      });
                                    },
                                    child: Text(
                                      isHi ? 'फ़िल्टर रीसेट करें' : 'Reset Filters',
                                      style: GoogleFonts.poppins(
                                        color: _primaryMaroon,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            color: _primaryMaroon,
                            onRefresh: _loadPandits,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: items.length,
                              itemBuilder: (context, index) {
                                final p = items[index];
                                return _buildPanditCard(p, isHi);
                              },
                            ),
                          ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPanditCard(Map<String, dynamic> pandit, bool isHi) {
    final loc = EntityLocalizer.localizeAstrologer(pandit, isHi);
    final name = loc['name'] ?? pandit['name'] ?? 'Pandit Ji';
    final title = loc['title'] ?? pandit['title'] ?? (isHi ? 'वैदिक आचार्य' : 'Vedic Acharya');
    final specs = (loc['specialities'] ?? pandit['specialities'] ?? '').toString();
    final exp = pandit['experience_years'] ?? 12;
    final rating = pandit['rating'] ?? 4.9;
    final city = isHi ? pandit['pandit_city_hi'] : pandit['pandit_city_en'];
    final temple = isHi ? pandit['pandit_temple_hi'] : pandit['pandit_temple_en'];
    final veda = isHi ? pandit['pandit_veda_hi'] : pandit['pandit_veda_en'];
    final dakshina = pandit['dakshina_start'] ?? 1500;
    final isOnline = pandit['is_online'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 68,
                      height: 68,
                      child: AppImage(
                        imageUrl: (pandit['avatar_url'] ?? '').toString(),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  if (isOnline)
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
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
                            name,
                            style: const TextStyle(
                              fontFamily: 'Headway',
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _darkCharcoal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF8E1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFFE082)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 13),
                              const SizedBox(width: 2),
                              Text(
                                '$rating',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF92400E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _primaryMaroon,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 13, color: Colors.grey),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '$city • $exp+ ${isHi ? "वर्ष" : "yrs"}',
                            style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Veda & Temple Affiliation
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _tagChip('📜 $veda', const Color(0xFFFFF5EB), const Color(0xFF9A3412)),
              _tagChip('🛕 $temple', const Color(0xFFFDF2F2), _primaryMaroon),
            ],
          ),
          if (specs.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              specs,
              style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade700),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const Divider(height: 18, color: _cardBorder),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isHi ? 'प्रारंभिक दक्षिणा' : 'Starting Dakshina',
                    style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600),
                  ),
                  Text(
                    '₹$dakshina',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _primaryMaroon,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () => _consultPandit(pandit),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                label: Text(
                  isHi ? 'बात करें' : 'Consult',
                  style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryMaroon,
                  side: const BorderSide(color: _primaryMaroon),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _bookPandit(pandit, isHi),
                icon: const Icon(Icons.local_fire_department_rounded, size: 15),
                label: Text(
                  isHi ? 'पंडित बुक करें' : 'Book Pandit',
                  style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryMaroon,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tagChip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
