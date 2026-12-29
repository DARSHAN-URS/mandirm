import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/razorpay_service.dart';
import '../../../services/devotee_data_service.dart';
import '../../../services/supabase_service.dart';
import '../../shop/screens/prasad_orders_screen.dart';
import 'chadhawa_booking_view_screen.dart';
import '../../common/widgets/mandirm_header.dart';
import '../../common/widgets/faq_section.dart';
import '../../common/widgets/app_image.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/l10n/entity_localizer.dart';
import '../../../core/l10n/google_translate_service.dart';

class ChadhawaScreen extends StatefulWidget {
  final VoidCallback? onBrowsePujas;
  final String? initialTempleId;
  final String? initialTempleName;
  const ChadhawaScreen({
    super.key,
    this.onBrowsePujas,
    this.initialTempleId,
    this.initialTempleName,
  });

  @override
  State<ChadhawaScreen> createState() => _ChadhawaScreenState();
}

class _ChadhawaScreenState extends State<ChadhawaScreen> {
  int _selectedCategoryIndex = 0;
  int _cartCount = 0;
  List<Map<String, dynamic>> _chadhawaEvents = [];
  bool _eventsLoading = true;
  Map<String, dynamic>? _selectedEvent;
  List<Map<String, dynamic>> _samagriList = [];
  final Map<String, int> _selectedSamagriQty = {};
  String? _selectedTempleId;
  String? _selectedTempleName;

  @override
  void initState() {
    super.initState();
    GoogleTranslateService().version.addListener(_onTranslationUpdate);
    _selectedTempleId = widget.initialTempleId;
    _selectedTempleName = widget.initialTempleName;
    _loadLiveTemples();
    _loadChadhawaEvents();
    _loadBackendChadhawa();
    _loadChadavaSamagri();
  }

  void _onTranslationUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    GoogleTranslateService().version.removeListener(_onTranslationUpdate);
    super.dispose();
  }

  Future<void> _loadChadhawaEvents() async {
    try {
      final events = await ApiService().getChadhawaEvents(activeOnly: true);
      if (mounted) {
        setState(() {
          _chadhawaEvents = events;
          _eventsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _eventsLoading = false;
        });
      }
    }
  }

  void _selectEvent(Map<String, dynamic> ev) {
    setState(() {
      _selectedEvent = ev;
      _selectedSamagriQty.clear();
      final templeName = ev['temple_name']?.toString();
      final templeId = ev['temple_id']?.toString();
      if (templeName != null && templeName.isNotEmpty) {
        _selectedTempleName = templeName;
      }
      if (templeId != null && templeId.isNotEmpty) {
        _selectedTempleId = templeId;
      }
    });
  }

  List<String> get _selectedEventLinkedIds {
    final raw = _selectedEvent?['linked_offering_ids'];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return [];
  }

  @override
  void didUpdateWidget(covariant ChadhawaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTempleName != oldWidget.initialTempleName &&
        widget.initialTempleName != null &&
        widget.initialTempleName!.isNotEmpty) {
      _applyInitialTemple(widget.initialTempleId, widget.initialTempleName);
    }
  }

  void _applyInitialTemple(String? templeId, String? templeName) {
    if (_popularTemples.isEmpty) {
      setState(() {
        _selectedTempleId = templeId;
        _selectedTempleName = templeName;
      });
      return;
    }
    final match = _popularTemples.firstWhere(
      (t) =>
          (templeId != null && t['id']?.toString() == templeId) ||
          (templeName != null &&
              t['name']?.toString().toLowerCase() == templeName.toLowerCase()),
      orElse: () => _popularTemples.first,
    );
    setState(() {
      _selectedTempleId = match['id']?.toString();
      _selectedTempleName = match['name']?.toString();
    });
  }

  Future<void> _loadChadavaSamagri() async {
    try {
      final items = await ApiService().getChadavaSamagri(activeOnly: true);
      if (mounted) {
        setState(() {
          _samagriList = items;
        });
      }
    } catch (_) {}
  }

  void _updateSamagriQty(Map<String, dynamic> item, int delta) {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final maxQty = ((item['quantity'] as num?)?.toInt() ?? 10).clamp(1, 999);
    setState(() {
      final current = _selectedSamagriQty[id] ?? 0;
      final next = (current + delta).clamp(0, maxQty);
      if (next == 0) {
        _selectedSamagriQty.remove(id);
      } else {
        _selectedSamagriQty[id] = next;
      }
    });
  }

  List<Map<String, dynamic>> get _selectedSamagriItems {
    return _samagriList.where((s) {
      final id = s['id']?.toString() ?? '';
      return (_selectedSamagriQty[id] ?? 0) > 0;
    }).map((s) {
      final id = s['id']?.toString() ?? '';
      final qty = _selectedSamagriQty[id] ?? 0;
      final price = (s['price'] as num?)?.toDouble() ?? 0.0;
      return {
        ...s,
        'chosen_qty': qty,
        'subtotal': price * qty,
      };
    }).toList();
  }

  double get _samagriTotal {
    return _selectedSamagriItems.fold<double>(
      0.0,
      (sum, item) => sum + ((item['subtotal'] as num?)?.toDouble() ?? 0.0),
    );
  }

  Future<void> _loadLiveTemples() async {
    try {
      final temples = await ApiService().getTemples(limit: 20);
      if (temples.isNotEmpty && mounted) {
        setState(() {
          _popularTemples.clear();
          for (final t in temples) {
            _popularTemples.add({
              'id': t['id']?.toString() ?? '',
              'name': t['name']?.toString() ?? 'Sacred Temple',
              'name_hi': t['name_hi']?.toString() ?? t['name']?.toString() ?? 'पवित्र मंदिर',
              'location': '${t['city'] ?? ''}, ${t['state'] ?? ''}',
              'asset': (t['image_url'] != null && t['image_url'].toString().isNotEmpty)
                  ? t['image_url'].toString()
                  : AppConstants.chadavaTempleKashiAsset,
              'category': (t['deity']?.toString().toLowerCase().contains('shiva') ?? false) ? 'shiva' : 'all',
              'deity': t['deity']?.toString() ?? 'Sanatan Deity',
            });
          }
          if (_popularTemples.isNotEmpty) {
            final match = _popularTemples.firstWhere(
              (t) =>
                  (_selectedTempleId != null && t['id']?.toString() == _selectedTempleId) ||
                  (_selectedTempleName != null &&
                      t['name']?.toString().toLowerCase() == _selectedTempleName!.toLowerCase()),
              orElse: () => _popularTemples.first,
            );
            _selectedTempleId = match['id']?.toString();
            _selectedTempleName = match['name']?.toString();
          }
        });
      }
    } catch (_) {}
  }

  // Visual Colors matching screenshot
  static const Color _primaryMaroon = Color(0xFF7A0C16);
  static const Color _darkCharcoal = Color(0xFF1E1E1E);
  static const Color _cardBorder = Color(0xFFEFE6D8);
  static const Color _accentYellow = Color(0xFFFDCB06);

  // 1. Categories (7 Circular Items)
  List<Map<String, dynamic>> get _categories {
    final isHi = LocaleService().isHindi;
    return [
      {
        'id': 'all',
        'title': isHi ? 'सभी\nचढ़ावा' : 'All\nChadava',
        'asset': AppConstants.chadavaCatAllAsset,
        'isGridIcon': true,
      },
      {
        'id': 'shiva',
        'title': isHi ? 'शिव\nमंदिर' : 'Shiva\nTemple',
        'asset': AppConstants.chadavaCatShivaAsset,
        'isGridIcon': false,
      },
      {
        'id': 'vishnu',
        'title': isHi ? 'विष्णु\nमंदिर' : 'Vishnu\nTemple',
        'asset': AppConstants.chadavaCatVishnuAsset,
        'isGridIcon': false,
      },
      {
        'id': 'hanuman',
        'title': isHi ? 'हनुमान\nमंदिर' : 'Hanuman\nTemple',
        'asset': AppConstants.chadavaCatHanumanAsset,
        'isGridIcon': false,
      },
      {
        'id': 'devi',
        'title': isHi ? 'देवी\nमंदिर' : 'Devi\nTemple',
        'asset': AppConstants.chadavaCatDeviAsset,
        'isGridIcon': false,
      },
      {
        'id': 'ganesh',
        'title': isHi ? 'गणेश\nमंदिर' : 'Ganesh\nTemple',
        'asset': AppConstants.chadavaCatGaneshAsset,
        'isGridIcon': false,
      },
      {
        'id': 'other',
        'title': isHi ? 'अन्य\nमंदिर' : 'Other\nTemples',
        'asset': AppConstants.chadavaCatOtherAsset,
        'isGridIcon': false,
      },
    ];
  }

  // Popular Chadava Cards loaded directly from database
  final List<Map<String, dynamic>> _popularChadavas = []; /*

  @override
  void initState() {
    super.initState();
    _loadBackendChadhawa();
  }

  */ Future<void> _loadBackendChadhawa() async {
    try {
      final backendOfferings = await ApiService().getChadhawaOfferings();
      if (backendOfferings.isNotEmpty && mounted) {
        setState(() {
          _popularChadavas.clear();
          for (final bo in backendOfferings) {
            final id = bo['id']?.toString() ?? 'CHD_${bo.hashCode}';
            _popularChadavas.add({
              ...bo,
              'id': id,
              'title': EntityLocalizer.localizeChadhawa(bo, false)['title'],
              'location': EntityLocalizer.localizeChadhawa(bo, false)['location'],
              'rating': '4.9',
              'reviews': '1,250',
              'price': (bo['price'] as num?)?.toInt() ?? 251,
              'isMostPopular': true,
              'asset': bo['image_url'] ?? AppConstants.chadavaCardMahakalAsset,
              'category': (bo['category'] ?? 'shiva').toString().toLowerCase(),
              'includes': [
                'Gotra Sankalp Arpan',
                'Priest Vedic Recitation',
                'Sanctified Temple Prasadam',
              ],
            });
          }
        });
      }
    } catch (_) {}
  }

  // 3. Types of Chadava (8 items)
  List<Map<String, dynamic>> get _chadavaTypes {
    final isHi = LocaleService().isHindi;
    return [
      {
        'id': 'type_flower',
        'title': isHi ? 'पुष्प अर्पण' : 'Flower Offering',
        'desc': isHi ? 'पवित्र ताजे पुष्प व सुगंधित माला' : 'Fresh fragrant garlands & flowers',
        'priceText': isHi ? '₹ 51 से' : 'From ₹ 51',
        'amount': 51,
        'asset': AppConstants.chadavaTypeFlowerAsset,
      },
      {
        'id': 'type_coconut',
        'title': isHi ? 'श्रीफल अर्पण' : 'Coconut Offering',
        'desc': isHi ? 'शुभ कार्य सिद्धि हेतु पवित्र श्रीफल' : 'Auspicious sacred coconut for wish fulfillment',
        'priceText': isHi ? '₹ 101 से' : 'From ₹ 101',
        'amount': 101,
        'asset': AppConstants.chadavaTypeCoconutAsset,
      },
      {
        'id': 'type_sweet',
        'title': isHi ? 'मिष्ठान अर्पण' : 'Sweet Offering',
        'desc': isHi ? 'पवित्र मोदक, पेड़ा व माखन भोग' : 'Sanctified modak, peda & bhog sweets',
        'priceText': isHi ? '₹ 151 से' : 'From ₹ 151',
        'amount': 151,
        'asset': AppConstants.chadavaTypeSweetAsset,
      },
      {
        'id': 'type_lamp',
        'title': isHi ? 'घृत दीप अर्पण' : 'Ghee Lamp',
        'desc': isHi ? 'अखंड ज्योति व देशी घी का दीपक' : 'Akhand pure cow ghee deepam',
        'priceText': isHi ? '₹ 51 से' : 'From ₹ 51',
        'amount': 51,
        'asset': AppConstants.chadavaTypeLampAsset,
      },
      {
        'id': 'type_rudraksha',
        'title': isHi ? 'रुद्राक्ष माला' : 'Rudraksha Mala',
        'desc': isHi ? 'पंचमुखी सिद्ध रुद्राक्ष माला अर्पण' : 'Consecrated 5-mukhi holy rudraksha mala',
        'priceText': isHi ? '₹ 251 से' : 'From ₹ 251',
        'amount': 251,
        'asset': AppConstants.chadavaTypeRudrakshaAsset,
      },
      {
        'id': 'type_vastra',
        'title': isHi ? 'वस्त्र अर्पण' : 'Vastra Offering',
        'desc': isHi ? 'पीतांबर व माता की लाल चुनरी' : 'Sacred pitambar or red mata chunri',
        'priceText': isHi ? '₹ 251 से' : 'From ₹ 251',
        'amount': 251,
        'asset': AppConstants.chadavaTypeVastraAsset,
      },
      {
        'id': 'type_sindoor',
        'title': isHi ? 'सिंदूर व चोला' : 'Sindoor & Chola',
        'desc': isHi ? 'हनुमान जी को पवित्र चोला व सिंदूर' : 'Sacred vermilion & chola for Hanuman Ji',
        'priceText': isHi ? '₹ 201 से' : 'From ₹ 201',
        'amount': 201,
        'asset': AppConstants.chadavaCatHanumanAsset,
      },
      {
        'id': 'type_panchamrit',
        'title': isHi ? 'पंचामृत अभिषेक' : 'Panchamrit Seva',
        'desc': isHi ? 'दूध, दही, घी, शहद व गंगाजल' : 'Holy milk, curd, honey, ghee & gangajal',
        'priceText': isHi ? '₹ 351 से' : 'From ₹ 351',
        'amount': 351,
        'asset': AppConstants.chadavaCardMahakalAsset,
      },
    ];
  }

  // 4. Popular Temples (8 items)
  final List<Map<String, dynamic>> _popularTemples = []; /*
    {
      'id': 'temple_mahakal',
      'name': 'Mahakaleshwar',
      'name_hi': 'महाकालेश्वर',
      'location': 'Ujjain, MP',
      'asset': AppConstants.chadavaTempleMahakalAsset,
      'category': 'shiva',
      'deity': 'Lord Shiva (Mahakal)',
    },
    {
      'id': 'temple_kashi',
      'name': 'Kashi Vishwanath',
      'name_hi': 'काशी विश्वनाथ',
      'location': 'Varanasi, UP',
      'asset': AppConstants.chadavaTempleKashiAsset,
      'category': 'shiva',
      'deity': 'Lord Shiva (Vishwanath)',
    },
    {
      'id': 'temple_kedarnath',
      'name': 'Kedarnath',
      'name_hi': 'केदारनाथ',
      'location': 'Uttarakhand',
      'asset': AppConstants.chadavaTempleKedarnathAsset,
      'category': 'shiva',
      'deity': 'Lord Shiva (Kedarnath)',
    },
    {
      'id': 'temple_tirupati',
      'name': 'Tirupati Balaji',
      'name_hi': 'तिरुपति बालाजी',
      'location': 'Andhra Pradesh',
      'asset': AppConstants.chadavaTempleTirupatiAsset,
      'category': 'vishnu',
      'deity': 'Lord Venkateswara',
    },
    {
      'id': 'temple_siddhivinayak',
      'name': 'Siddhivinayak',
      'name_hi': 'सिद्धिविनायक',
      'location': 'Mumbai, MH',
      'asset': AppConstants.chadavaTempleSiddhivinayakAsset,
      'category': 'ganesh',
      'deity': 'Lord Ganesha',
    },
    {
      'id': 'temple_kamakhya',
      'name': 'Kamakhya Devi',
      'name_hi': 'कामाख्या देवी',
      'location': 'Guwahati, Assam',
      'asset': AppConstants.chadavaCatDeviAsset,
      'category': 'devi',
      'deity': 'Maa Kamakhya Shakti',
    },
    {
      'id': 'temple_rammandir',
      'name': 'Ayodhya Ram Mandir',
      'name_hi': 'अयोध्या राम मंदिर',
      'location': 'Ayodhya, UP',
      'asset': AppConstants.chadavaCatVishnuAsset,
      'category': 'vishnu',
      'deity': 'Bhagwan Shri Ram',
    },
    {
      'id': 'temple_mehandipur',
      'name': 'Mehandipur Balaji',
      'name_hi': 'मेहंदीपुर बालाजी',
      'location': 'Dausa, Rajasthan',
      'asset': AppConstants.chadavaCatHanumanAsset,
      'category': 'hanuman',
      'deity': 'Shri Hanuman Ji',
    },
  ];

  */ /// Sheet 1: All Popular Chadavas with interactive category filters
  void _openAllPopularChadavasSheet() {
    int activeFilterIndex = _selectedCategoryIndex;
    final isHi = LocaleService().isHindi;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            List<Map<String, dynamic>> items = _popularChadavas;
            if (activeFilterIndex > 0) {
              final cat = _categories[activeFilterIndex]['id'] as String;
              items = _popularChadavas.where((c) => c['category'] == cat).toList();
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Color(0xFFFBF8F3),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isHi ? 'सभी लोकप्रिय चढ़ावा' : 'All Popular Chadavas',
                              style: TextStyle(fontFamily: 'Headway', 
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: _primaryMaroon,
                              ),
                            ),
                            Text(
                              isHi ? 'पवित्र मंदिरों में संकल्प के साथ चढ़ावा अर्पित करें' : 'Sanctified offerings across holy temples',
                              style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 22),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      children: List.generate(_categories.length, (i) {
                        final cat = _categories[i];
                        final bool isSel = activeFilterIndex == i;
                        final String titleClean = (cat['title'] as String).replaceAll('\n', ' ');
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(
                              titleClean,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                color: isSel ? Colors.white : _darkCharcoal,
                              ),
                            ),
                            selected: isSel,
                            selectedColor: _primaryMaroon,
                            backgroundColor: Colors.white,
                            checkmarkColor: Colors.white,
                            side: BorderSide(
                              color: isSel ? _primaryMaroon : const Color(0xFFDECDB4),
                            ),
                            onSelected: (val) {
                              setModalState(() {
                                activeFilterIndex = i;
                              });
                            },
                          ),
                        );
                      }),
                    ),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Text(
                              isHi ? 'इस श्रेणी में कोई चढ़ावा उपलब्ध नहीं है' : 'No Chadavas in this category',
                              style: GoogleFonts.poppins(color: Colors.grey.shade600),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                            physics: const BouncingScrollPhysics(),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _cardBorder),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.brown.withAlpha(8),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: AppImage.asset(
                                        item['asset'] as String,
                                        width: 72,
                                        height: 72,
                                        fit: BoxFit.cover,
                                        errorWidget: const Icon(Icons.temple_hindu, color: _primaryMaroon, size: 30),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (isHi ? item['title_hi'] : null) as String? ?? item['title'] as String,
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: _darkCharcoal,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            (isHi ? item['location_hi'] : null) as String? ?? item['location'] as String,
                                            style: GoogleFonts.poppins(
                                              fontSize: 10.5,
                                              color: Colors.grey.shade600,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              const Icon(Icons.star_rounded, size: 13, color: Color(0xFFFFB300)),
                                              const SizedBox(width: 2),
                                              Text(
                                                '${item['rating']}',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                              const Spacer(),
                                              Text(
                                                '₹${item['price']}',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: _primaryMaroon,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _primaryMaroon,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        _openBookingModal(item);
                                      },
                                      child: Text(
                                        isHi ? 'अर्पित करें' : 'Offer',
                                        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Sheet 2: All Types of Chadava
  void _openAllChadavaTypesSheet() {
    final isHi = LocaleService().isHindi;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.8,
          decoration: const BoxDecoration(
            color: Color(0xFFFBF8F3),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isHi ? 'चढ़ावा के सभी प्रकार' : 'All Types of Chadava',
                          style: TextStyle(fontFamily: 'Headway', 
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _primaryMaroon,
                          ),
                        ),
                        Text(
                          isHi ? 'पवित्र अर्पण सामग्री चुनें' : 'Select sacred offering items for sanctum seva',
                          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 22),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(14),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _chadavaTypes.length,
                  itemBuilder: (context, index) {
                    final type = _chadavaTypes[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _cardBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.brown.withAlpha(8),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: 60,
                              height: 60,
                              color: const Color(0xFFFAFAFA),
                              child: AppImage.asset(
                                type['asset'] as String,
                                fit: BoxFit.contain,
                                errorWidget: const Icon(Icons.image, color: Colors.grey),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  type['title'] as String,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _darkCharcoal,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  type['desc']?.toString() ?? '',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  type['priceText'] as String,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _primaryMaroon,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primaryMaroon,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openBookingModal(type);
                            },
                            child: Text(
                              isHi ? 'अर्पित करें' : 'Offer',
                              style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Sheet 3: All Popular Temples
  void _openAllPopularTemplesSheet() {
    final isHi = LocaleService().isHindi;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.8,
          decoration: const BoxDecoration(
            color: Color(0xFFFBF8F3),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isHi ? 'सभी प्रसिद्ध मंदिर' : 'All Popular Temples',
                          style: TextStyle(fontFamily: 'Headway', 
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _primaryMaroon,
                          ),
                        ),
                        Text(
                          isHi ? 'अपने इष्टदेव के पावन धाम में चढ़ावा अर्पित करें' : 'Holy sanctums welcoming online chadava offerings',
                          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 22),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(14),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _popularTemples.length,
                  itemBuilder: (context, index) {
                    final temple = _popularTemples[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _cardBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.brown.withAlpha(8),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: AppImage.asset(
                              temple['asset'] as String,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              errorWidget: const Icon(Icons.temple_hindu, color: _primaryMaroon, size: 30),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (isHi ? temple['name_hi'] : null) as String? ?? temple['name'] as String,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _darkCharcoal,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_rounded, size: 12, color: Color(0xFF757575)),
                                    const SizedBox(width: 2),
                                    Text(
                                      temple['location'] as String,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  temple['deity']?.toString() ?? '',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: _primaryMaroon,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primaryMaroon,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openBookingModal(temple);
                            },
                            child: Text(
                              isHi ? 'चढ़ावा दें' : 'Offer',
                              style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Sheet 4: Special Chadava Packages
  void _openSpecialPackagesSheet() {
    final isHi = LocaleService().isHindi;
    final List<Map<String, dynamic>> packages = [
      {
        'id': 'PKG-01',
        'title': isHi ? 'सम्पूर्ण परिवार सुख-शांति पैकेज' : 'Sampurna Parivar Sukh Shanti Seva',
        'location': 'Mahakaleshwar & Kashi Sanctum',
        'price': 1100,
        'asset': AppConstants.chadavaPackagesBannerAsset,
        'features': [
          isHi ? 'अखंड घृत दीप प्रज्वलन' : 'Akhand Pure Ghee Deepam',
          isHi ? 'परिवार के सभी सदस्यों का गोत्र संकल्प' : 'Gotra Sankalp for whole family',
          isHi ? 'पवित्र श्रीफल, पुष्प माला व पंचामृत भोग' : 'Sacred Shrifal, Garlands & Panchamrit',
          isHi ? 'व्हाट्सएप पर 1 मिनट का विशेष वीडियो दर्शन' : '1-Min Personalized Aarti Video Clip on WhatsApp',
        ],
      },
      {
        'id': 'PKG-02',
        'title': isHi ? 'महारुद्र शांति एवं संरक्षण पैकेज' : 'Maha Rudra Shanti & Protection Seva',
        'location': 'Shri Kedarnath & Mahakal Jyotirlinga',
        'price': 501,
        'asset': AppConstants.chadavaCardMahakalAsset,
        'features': [
          isHi ? '108 बेलपत्र अर्पण' : '108 Sacred Bilva Patra Offering',
          isHi ? 'भस्म व धतूरा अर्पण' : 'Sacred Bhasma & Dhatura Offering',
          isHi ? 'रुद्र गायत्री महामंत्र उच्चारण' : 'Rudra Gayatri Chanting with devotee Gotra',
        ],
      },
      {
        'id': 'PKG-03',
        'title': isHi ? 'नवग्रह दोष निवारण एवं समृद्धि पैकेज' : 'Navgraha Dosha Nivaran Seva',
        'location': 'Tirupati Balaji Sanctum',
        'price': 751,
        'asset': AppConstants.chadavaCardVishnuAsset,
        'features': [
          isHi ? 'नवधान्य एवं सरसों तेल दीप अर्पण' : '9-Grain Offering & Mustard Oil Lamp',
          isHi ? 'पीतांबर वस्त्र अर्पण' : 'Pitambar Vastra Offering',
          isHi ? 'संकल्पित रक्षा सूत्र प्रसाद' : 'Sanctified Raksha Sutra Blessing',
        ],
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.8,
          decoration: const BoxDecoration(
            color: Color(0xFFFBF8F3),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isHi ? 'विशेष चढ़ावा पैकेज' : 'Special Chadava Packages',
                          style: TextStyle(fontFamily: 'Headway', 
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _primaryMaroon,
                          ),
                        ),
                        Text(
                          isHi ? 'पारिवारिक सुख, शांति एवं ग्रह निवारण हेतु' : 'Comprehensive family & planetary prosperity seva',
                          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 22),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(14),
                  physics: const BouncingScrollPhysics(),
                  itemCount: packages.length,
                  itemBuilder: (context, index) {
                    final pkg = packages[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFFD54F)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.brown.withAlpha(10),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  pkg['title'] as String,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: _primaryMaroon,
                                  ),
                                ),
                              ),
                              Text(
                                '₹${pkg['price']}',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFFC62828),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.temple_hindu, size: 12, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                pkg['location'] as String,
                                style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...((pkg['features'] as List<String>).map((f) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.check_circle_rounded, size: 14, color: Color(0xFF2E7D32)),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        f,
                                        style: GoogleFonts.poppins(fontSize: 11, color: _darkCharcoal),
                                      ),
                                    ),
                                  ],
                                ),
                              ))),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 38,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryMaroon,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                _openBookingModal(pkg);
                              },
                              child: Text(
                                isHi ? 'यह पैकेज बुक करें • ₹${pkg['price']}' : 'Book This Package • ₹${pkg['price']}',
                                style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Sheet 5: Trust & Assurance Info
  void _openTrustInfoSheet(int initialTab) {
    final isHi = LocaleService().isHindi;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_user_rounded, color: _primaryMaroon, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        isHi ? 'मंदिरम् विश्वसनीयता एवं संकल्प' : 'Mandirm Trust Assurance',
                        style: TextStyle(fontFamily: 'Headway', fontSize: 17, fontWeight: FontWeight.w700, color: _primaryMaroon),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 16),
              _buildTrustItem(
                Icons.verified_user_outlined,
                isHi ? '100% सुरक्षित एवं प्रामाणिक' : '100% Safe & Sanctified',
                isHi ? 'सभी अनुष्ठान एवं चढ़ावा प्राचीन सनातन नियमों के अनुसार संपन्न कराए जाते हैं।' : 'All rituals follow strict Sanatan Vedic traditions.',
              ),
              const SizedBox(height: 12),
              _buildTrustItem(
                Icons.spa_outlined,
                isHi ? 'सत्यापित मंदिर एवं आचार्य' : 'Verified Sanctums & Priests',
                isHi ? 'मंदिरम्-सत्यापित मुख्य आचार्यों द्वारा आपके नाम-गोत्र का शुद्ध उच्चारण किया जाता है।' : 'Conducted only by verified purohits with authentic gotra recitation.',
              ),
              const SizedBox(height: 12),
              _buildTrustItem(
                Icons.video_camera_back_outlined,
                isHi ? 'अभिमंत्रित महाप्रसाद एवं रसीद' : 'Consecrated Prasad & Receipt',
                isHi ? 'अर्पण उपरांत मंदिर भस्म, रक्षा सूत्र व सूखा प्रसाद सुरक्षित आपके पते पर प्रेषित किया जाता है।' : 'Sanctified temple prasad, bhasma & raksha sutra safely dispatched to your doorstep.',
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryMaroon,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    isHi ? 'समझ गए • हर हर महादेव' : 'Understood • Har Har Mahadev',
                    style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTrustItem(IconData icon, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _primaryMaroon, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: _darkCharcoal),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openBookingModal(Map<String, dynamic> item) {
    final user = SupabaseService().currentUser;
    final profile = SupabaseService().currentProfile;
    final devoteeName = profile?.fullName ??
        (user?.userMetadata?['full_name'] as String?) ??
        (user?.userMetadata?['name'] as String?) ??
        '';
    final devoteeGotra = profile?.gotra ??
        (user?.userMetadata?['gotra'] as String?) ??
        'Kashyap';
    final nameController = TextEditingController(text: devoteeName);
    final gotraController = TextEditingController(text: devoteeGotra);
    int selectedAmount = ((item['price'] ?? item['amount'] ?? 251) as num).toInt();
    final isHi = LocaleService().isHindi;
    double walletBalance = profile?.walletBalance ?? 0.0;
    String selectedPaymentMethod = walletBalance >= selectedAmount ? 'Sacred Wallet' : 'Razorpay';
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title & Close
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.volunteer_activism_rounded,
                                color: _primaryMaroon, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              isHi ? 'पवित्र चढ़ावा अर्पित करें' : 'Offer Sacred Chadava',
                              style: const TextStyle(
                                fontFamily: 'Headway',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: _primaryMaroon,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 22),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(height: 16),

                    // Selected item info
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF9ED),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFFE0B2)),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: AppImage.asset(
                              item['asset'] as String,
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                              errorWidget: const Icon(
                                  Icons.temple_hindu_rounded,
                                  color: _primaryMaroon),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Builder(
                                  builder: (_) {
                                    final loc = EntityLocalizer.localizeChadhawa(item, isHi);
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          loc['title'] ?? loc['name'] ?? (isHi ? 'पवित्र चढ़ावा' : 'Sacred Chadava'),
                                          style: GoogleFonts.poppins(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: _darkCharcoal,
                                          ),
                                        ),
                                        Text(
                                          loc['location'] ?? (isHi ? 'वैदिक मंदिर गर्भगृह' : 'Vedic Temple Sanctum'),
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            color: Colors.brown.shade700,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Devotee Name
                    Text(
                      isHi ? 'भक्त का नाम (संकल्प हेतु) *' : 'Devotee Name (for Temple Sankalp) *',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.person_outline, color: _primaryMaroon),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Gotra
                    Text(
                      isHi ? 'गोत्र (वंश परम्परा)' : 'Gotra (Family Lineage)',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: gotraController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.family_restroom_rounded,
                            color: _primaryMaroon),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Amount Options
                    Text(
                      isHi ? 'चढ़ावा सेवा राशि चुनें' : 'Offering Seva Amount',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [51, 101, 251, 501].map((amt) {
                        final bool isSel = selectedAmount == amt;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setModalState(() {
                                selectedAmount = amt;
                                if (selectedPaymentMethod == 'Sacred Wallet' && walletBalance < amt) {
                                  selectedPaymentMethod = 'Razorpay';
                                }
                              });
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSel ? _primaryMaroon : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSel ? _primaryMaroon : Colors.grey.shade300,
                                ),
                              ),
                              child: Text(
                                '₹$amt',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isSel ? Colors.white : _darkCharcoal,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 16),

                    // Payment Options (Sacred Wallet vs Razorpay)
                    Text(
                      isHi ? 'भुगतान विधि चुनें' : 'Choose Payment Method',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFDF9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _cardBorder),
                      ),
                      child: Column(
                        children: [
                          RadioListTile<String>(
                            dense: true,
                            activeColor: _primaryMaroon,
                            value: 'Sacred Wallet',
                            groupValue: selectedPaymentMethod,
                            title: Row(
                              children: [
                                const Icon(Icons.account_balance_wallet_rounded,
                                    size: 16, color: Color(0xFFD4AF37)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    isHi
                                        ? 'पवित्र वॉलेट (शेष: ₹${walletBalance.toInt()})'
                                        : 'Sacred Wallet (Bal: ₹${walletBalance.toInt()})',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _darkCharcoal,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    isHi ? '1:1 रुपया' : '1:1 Rupee',
                                    style: GoogleFonts.poppins(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF2E7D32),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              walletBalance >= selectedAmount
                                  ? (isHi ? '1-क्लिक त्वरित समर्पण (बिना बैंक OTP)' : 'Instant 1-click offering deduction')
                                  : (isHi ? 'अपर्याप्त वॉलेट बैलेंस (रेज़रपे चुनें)' : 'Insufficient balance (Recharge needed)'),
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: walletBalance >= selectedAmount
                                    ? Colors.grey.shade600
                                    : Colors.red.shade700,
                              ),
                            ),
                            onChanged: (val) {
                              setModalState(() => selectedPaymentMethod = val ?? 'Sacred Wallet');
                            },
                          ),
                          const Divider(height: 1),
                          RadioListTile<String>(
                            dense: true,
                            activeColor: _primaryMaroon,
                            value: 'Razorpay',
                            groupValue: selectedPaymentMethod,
                            title: Row(
                              children: [
                                const Icon(Icons.payment_rounded,
                                    size: 16, color: _primaryMaroon),
                                const SizedBox(width: 6),
                                Text(
                                  isHi
                                      ? 'रेज़रपे (UPI / कार्ड्स / नेटबैंकिंग)'
                                      : 'Razorpay (UPI / Cards / NetBanking)',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _darkCharcoal,
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              'GPay, PhonePe, Paytm, RuPay, All UPI & Cards',
                              style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600),
                            ),
                            onChanged: (val) {
                              setModalState(() => selectedPaymentMethod = val ?? 'Razorpay');
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // WhatsApp Video Assurance
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.videocam_outlined,
                              color: Color(0xFF2E7D32), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isHi
                                  ? 'चढ़ावा नामोच्चार का वीडियो व्हाट्सएप पर भेजा जाएगा'
                                  : 'Video of Chadava recitation will be shared on WhatsApp',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: const Color(0xFF1B5E20),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Confirm button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryMaroon,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: isProcessing
                            ? null
                            : () async {
                                final devotee = nameController.text.trim();
                                if (devotee.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(isHi ? 'कृपया भक्त का नाम दर्ज करें' : 'Please enter devotee name'),
                                    ),
                                  );
                                  return;
                                }

                                if (selectedPaymentMethod == 'Sacred Wallet' &&
                                    walletBalance < selectedAmount) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isHi
                                            ? 'वॉलेट बैलेंस अपर्याप्त है (₹${walletBalance.toInt()})। कृपया रेज़रपे चुनें।'
                                            : 'Insufficient wallet balance (₹${walletBalance.toInt()}). Please select Razorpay.',
                                      ),
                                      backgroundColor: Colors.red.shade800,
                                    ),
                                  );
                                  return;
                                }

                                final messenger = ScaffoldMessenger.of(context);
                                final nav = Navigator.of(context);
                                final modalNav = Navigator.of(ctx);
                                setModalState(() => isProcessing = true);
                                final bookingId = 'CHD-${DateTime.now().millisecondsSinceEpoch % 100000}';
                                String? verifiedPaymentId;

                                try {
                                  if (selectedPaymentMethod == 'Sacred Wallet') {
                                    final deductRes = await ApiService().deductWalletBalance(
                                      amount: selectedAmount.toDouble(),
                                      referenceType: 'chadhawa',
                                      referenceId: bookingId,
                                      description: 'Chadhawa Offering at ${item['location'] ?? 'Vedic Temple'}',
                                    );
                                    if (deductRes != null && deductRes['success'] == true) {
                                      final newBal = (deductRes['wallet_balance'] as num?)?.toDouble() ??
                                          (walletBalance - selectedAmount);
                                      if (profile != null) {
                                        SupabaseService().currentProfile =
                                            profile.copyWith(walletBalance: newBal);
                                      }
                                      verifiedPaymentId = deductRes['transaction_id']?.toString() ??
                                          'wallet_tx_$bookingId';
                                    }
                                  } else {
                                    // Native Razorpay Payment Flow
                                    final payRes = await RazorpayService().openPayment(
                                      amount: selectedAmount.toDouble(),
                                      referenceType: 'chadhawa_order',
                                      referenceId: bookingId,
                                      devoteeName: devotee,
                                      description: '${item['title'] ?? 'Sacred Chadava'} - ${item['location'] ?? 'Vedic Temple'}',
                                    );

                                    if (!payRes.isSuccess) {
                                      setModalState(() => isProcessing = false);
                                      if (mounted && payRes.errorMessage != null) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(payRes.errorMessage!),
                                            backgroundColor: AppColors.error,
                                          ),
                                        );
                                      }
                                      return;
                                    }

                                    verifiedPaymentId = payRes.paymentId ??
                                        'pay_rzp_${DateTime.now().millisecondsSinceEpoch}';
                                  }
                                } catch (e) {
                                  debugPrint('[ChadhawaScreen] Payment flow note: $e');
                                }

                                if (!mounted) return;
                                modalNav.pop();
                                setState(() => _cartCount++);

                                final bookingData = {
                                  'id': bookingId,
                                  'title': item['title'] ?? item['name'] ?? 'Sacred Chadava',
                                  'mandir': item['location'] ?? 'Vedic Temple Sanctum',
                                  'date': 'Today, Upcoming Aarti',
                                  'amount': '₹$selectedAmount',
                                  'status': 'Confirmed',
                                  'gotra': gotraController.text,
                                  'devoteeName': devotee,
                                  'pandit': 'Mandirm Verified Temple Priest',
                                  'prasadTracking': 'WHATSAPP-CLIP-PENDING',
                                  'prasadStatus': 'Sankalp Scheduled',
                                  'asset': item['asset'] ?? AppConstants.chadavaCardMahakalAsset,
                                  'type': 'chadhawa',
                                  'payment_method': selectedPaymentMethod,
                                  'payment_id': verifiedPaymentId,
                                };

                                DevoteeDataService().addBooking(bookingData);

                                // Persist to FastAPI backend with safe fallback
                                ApiService().createBooking({
                                  'chadhawa_id': item['id'] ?? 'chd_custom',
                                  'amount': selectedAmount,
                                  'devotee_name': devotee,
                                  'gotra': gotraController.text,
                                  'temple_name': item['location'] ?? 'Vedic Temple Sanctum',
                                  'date': 'Today, Upcoming Aarti',
                                  'payment_id': verifiedPaymentId,
                                }).catchError((e) {
                                  debugPrint('[ChadhawaScreen] Backend note: $e');
                                  return null;
                                });

                                // Navigate immediately to dedicated View Page!
                                nav.push(
                                  MaterialPageRoute(
                                    builder: (_) => ChadhawaBookingViewScreen(
                                      booking: bookingData,
                                      onBrowsePujas: widget.onBrowsePujas,
                                    ),
                                  ),
                                );

                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        const Icon(Icons.check_circle_rounded,
                                            color: Colors.white, size: 20),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            isHi
                                                ? '$devotee हेतु चढ़ावा (₹$selectedAmount) $selectedPaymentMethod द्वारा सफलतापूर्वक अर्पित!'
                                                : 'Chadava booked for $devotee (₹$selectedAmount) via $selectedPaymentMethod!',
                                            style: GoogleFonts.poppins(fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                    action: SnackBarAction(
                                      label: isHi ? 'देखें' : 'VIEW',
                                      textColor: const Color(0xFFFDCB06),
                                      onPressed: () {
                                        nav.push(
                                          MaterialPageRoute(
                                            builder: (_) => ChadhawaBookingViewScreen(
                                              booking: bookingData,
                                              onBrowsePujas: widget.onBrowsePujas,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    backgroundColor: AppColors.success,
                                    duration: const Duration(seconds: 4),
                                  ),
                                );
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
                                    ? 'चढ़ावा अर्पित करें • ₹$selectedAmount'
                                    : 'Offer Chadava • ₹$selectedAmount',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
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

  void _openMyOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PrasadOrdersScreen(onBrowsePujas: widget.onBrowsePujas),
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    // Filter popular chadava based on category & selected event
    List<Map<String, dynamic>> displayedChadavas = _popularChadavas;
    if (_selectedEvent != null && _selectedEventLinkedIds.isNotEmpty) {
      displayedChadavas = _popularChadavas
          .where((c) => _selectedEventLinkedIds.contains(c['id']?.toString()))
          .toList();
    } else if (_selectedCategoryIndex > 0) {
      final selectedCat = _categories[_selectedCategoryIndex]['id'] as String;
      final filtered =
          _popularChadavas.where((c) => c['category'] == selectedCat).toList();
      if (filtered.isNotEmpty) {
        displayedChadavas = filtered;
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F3), // Warm cream background from screenshot
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top Custom App Bar
              _buildTopAppBar(),

              // 2. Hero Banner ("Offer Chadava From Home")
              _buildHeroBanner(),

              // 3. Trust Badges Row (Safe & Secure, Authentic Temples, Instant Photos/Videos)
              _buildTrustBadgesRow(),

              // Booking & Chadhawa Support Helpline
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF9ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFD54F)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.mail_outline_rounded, size: 14, color: _primaryMaroon),
                    const SizedBox(width: 6),
                    Text(
                      LocaleService().isHindi ? 'चढ़ावा सहायता: ' : 'Chadava Support: ',
                      style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF5A1408)),
                    ),
                    Text(
                      'booking@mandirm.in',
                      style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: _primaryMaroon),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Sri Mandir Style: Events Discovery OR Selected Event Chadhava View
              if (_eventsLoading && _selectedEvent == null) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: _primaryMaroon),
                  ),
                ),
              ] else if (_chadhawaEvents.isNotEmpty && _selectedEvent == null) ...[
                _buildChadhawaEventsSection(),
                const SizedBox(height: 16),
              ] else ...[
                if (_selectedEvent != null) ...[
                  _buildSelectedEventBanner(),
                  const SizedBox(height: 12),
                ] else ...[
                  // 3B. Mandir Selection (Strict Isolation: Mandir connects only to Chadava Booking)
                  _buildMandirSelectionSection(),
                  const SizedBox(height: 12),
                ],

                // 3C. Available Chadava Samagri (Filtered to event when an event is selected)
                _buildChadavaSamagriSection(),

                // 3D. Live Booking Summary (if Samagri selected)
                if (_selectedSamagriItems.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildBookingSummaryCard(),
                ],

                const SizedBox(height: 12),

                if (_selectedEvent == null) ...[
                  // 4. Horizontal Categories Row (7 Circular Items)
                  _buildCategoryRow(),
                  const SizedBox(height: 14),
                ],

                // 5. Section: "Popular Chadava" or Event Offerings
                if (displayedChadavas.isNotEmpty) ...[
                  _buildPopularChadavaSection(displayedChadavas),
                  const SizedBox(height: 16),
                ],

                if (_selectedEvent == null) ...[
                  // 6. Section: "Popular Temples" (View All →)
                  _buildPopularTemplesSection(),
                  const SizedBox(height: 16),
                ],
              ],

              // 9. FAQ Section
              const FaqSection(serviceType: 'chadhawa'),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChadhawaEventsSection() {
    final isHi = LocaleService().isHindi;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isHi ? 'पावन चढ़ावा उत्सव एवं पूजाएं' : 'Sacred Chadhava Events & Pujas',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _darkCharcoal,
                      ),
                    ),
                    Text(
                      isHi
                          ? 'उत्सव चुनें और उससे जुड़ी चढ़ावा सामग्री अर्पित करें'
                          : 'Tap an event to view and offer its prescribed Chadhava',
                      style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3CD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_chadhawaEvents.length} ${isHi ? 'उत्सव' : 'Events'}',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _primaryMaroon,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _chadhawaEvents.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, idx) {
              final ev = _chadhawaEvents[idx];
              final title = isHi && ev['title_hi'] != null && ev['title_hi'].toString().isNotEmpty
                  ? ev['title_hi'].toString()
                  : (ev['title']?.toString() ?? '');
              final temple = isHi && ev['temple_name_hi'] != null && ev['temple_name_hi'].toString().isNotEmpty
                  ? ev['temple_name_hi'].toString()
                  : (ev['temple_name']?.toString() ?? '');
              final occasion = isHi && ev['occasion_hi'] != null && ev['occasion_hi'].toString().isNotEmpty
                  ? ev['occasion_hi'].toString()
                  : (ev['occasion']?.toString() ?? '');
              final eventDate = ev['event_date']?.toString() ?? '';
              final desc = isHi && ev['description_hi'] != null && ev['description_hi'].toString().isNotEmpty
                  ? ev['description_hi'].toString()
                  : (ev['description']?.toString() ?? '');
              final linkedCount = (ev['linked_offering_ids'] is List)
                  ? (ev['linked_offering_ids'] as List).length
                  : 0;
              final imgUrl = ev['image_url']?.toString() ?? AppConstants.chadavaTempleKashiAsset;

              return InkWell(
                onTap: () => _selectEvent(ev),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _cardBorder),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                            child: AppImage(
                              imageUrl: imgUrl,
                              height: 155,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          if (occasion.isNotEmpty || eventDate.isNotEmpty)
                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.75),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  [occasion, eventDate].where((s) => s.isNotEmpty).join(' • '),
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFFFE082),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.temple_hindu_rounded, size: 13, color: _primaryMaroon),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    temple,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: _primaryMaroon,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              title,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _darkCharcoal,
                              ),
                            ),
                            if (desc.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                desc,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF8E1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '$linkedCount ${isHi ? 'चढ़ावा विकल्प' : 'Chadhava Items'}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF7A4B00),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: _primaryMaroon,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    isHi ? 'चढ़ावा देखें →' : 'Offer Chadhava →',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedEventBanner() {
    final isHi = LocaleService().isHindi;
    final ev = _selectedEvent!;
    final title = isHi && ev['title_hi'] != null && ev['title_hi'].toString().isNotEmpty
        ? ev['title_hi'].toString()
        : (ev['title']?.toString() ?? '');
    final temple = isHi && ev['temple_name_hi'] != null && ev['temple_name_hi'].toString().isNotEmpty
        ? ev['temple_name_hi'].toString()
        : (ev['temple_name']?.toString() ?? '');
    final occasion = isHi && ev['occasion_hi'] != null && ev['occasion_hi'].toString().isNotEmpty
        ? ev['occasion_hi'].toString()
        : (ev['occasion']?.toString() ?? '');
    final eventDate = ev['event_date']?.toString() ?? '';
    final desc = isHi && ev['description_hi'] != null && ev['description_hi'].toString().isNotEmpty
        ? ev['description_hi'].toString()
        : (ev['description']?.toString() ?? '');
    final imgUrl = ev['image_url']?.toString() ?? AppConstants.chadavaTempleKashiAsset;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _selectedEvent = null;
                _selectedSamagriQty.clear();
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _cardBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.arrow_back_rounded, size: 16, color: _primaryMaroon),
                  const SizedBox(width: 6),
                  Text(
                    isHi ? 'सभी चढ़ावा उत्सव देखें' : 'All Chadhava Events',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _primaryMaroon,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFD54F)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                  child: AppImage(
                    imageUrl: imgUrl,
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (occasion.isNotEmpty || eventDate.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3CD),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            [occasion, eventDate].where((s) => s.isNotEmpty).join(' • '),
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _primaryMaroon,
                            ),
                          ),
                        ),
                      Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _darkCharcoal,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '🛕 $temple',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _primaryMaroon,
                        ),
                      ),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          desc,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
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

  Widget _buildMandirSelectionSection() {
    final isHi = LocaleService().isHindi;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.temple_hindu_rounded, color: _primaryMaroon, size: 18),
              const SizedBox(width: 8),
              Text(
                isHi ? '1. पवित्र मंदिर चुनें' : '1. Select Sacred Mandir',
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _darkCharcoal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF9F5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _cardBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _popularTemples.any((t) => t['name']?.toString() == _selectedTempleName)
                    ? _selectedTempleName
                    : (_popularTemples.isNotEmpty ? _popularTemples.first['name']?.toString() : null),
                hint: Text(
                  isHi ? 'मंदिर चुनें...' : 'Select a Mandir...',
                  style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey.shade600),
                ),
                items: _popularTemples.map((t) {
                  final name = t['name']?.toString() ?? '';
                  final displayName = isHi ? (t['name_hi']?.toString() ?? name) : name;
                  return DropdownMenuItem<String>(
                    value: name,
                    child: Text(
                      displayName,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val == null) return;
                  final match = _popularTemples.firstWhere(
                    (t) => t['name']?.toString() == val,
                    orElse: () => {},
                  );
                  setState(() {
                    _selectedTempleName = val;
                    _selectedTempleId = match['id']?.toString();
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChadavaSamagriSection() {
    final isHi = LocaleService().isHindi;
    final linkedIds = _selectedEventLinkedIds;
    final visibleSamagri = (_selectedEvent != null && linkedIds.isNotEmpty)
        ? _samagriList.where((s) => linkedIds.contains(s['id']?.toString())).toList()
        : _samagriList;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedEvent != null
                    ? (isHi ? 'इस उत्सव की चढ़ावा सामग्री' : 'Event Chadava Samagri')
                    : (isHi ? '2. चढ़ावा सामग्री चुनें' : '2. Select Chadava Samagri'),
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _darkCharcoal,
                ),
              ),
              if (_selectedSamagriItems.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3CD),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '₹${_samagriTotal.toInt()}',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _primaryMaroon,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (visibleSamagri.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _cardBorder),
              ),
              child: Text(
                isHi
                    ? 'वर्तमान में कोई सक्रिय चढ़ावा सामग्री उपलब्ध नहीं है।'
                    : 'No active Chadava Samagri items available right now.',
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleSamagri.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final item = visibleSamagri[idx];
                final id = item['id']?.toString() ?? '';
                final qty = _selectedSamagriQty[id] ?? 0;
                final maxQty = ((item['quantity'] as num?)?.toInt() ?? 10).clamp(1, 999);
                final price = ((item['price'] as num?)?.toDouble() ?? 0.0).toInt();
                final name = isHi && item['name_hi'] != null && item['name_hi'].toString().isNotEmpty
                    ? item['name_hi'].toString()
                    : (item['name']?.toString() ?? item['title']?.toString() ?? 'Samagri');
                final desc = isHi &&
                        item['description_hi'] != null &&
                        item['description_hi'].toString().isNotEmpty
                    ? item['description_hi'].toString()
                    : (item['description']?.toString() ?? '');
                final imgUrl = item['image_url']?.toString() ?? AppConstants.chadavaTempleKashiAsset;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: qty > 0 ? _primaryMaroon : _cardBorder,
                      width: qty > 0 ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: AppImage.asset(
                          imgUrl,
                          width: 66,
                          height: 66,
                          fit: BoxFit.cover,
                          errorWidget: const Icon(Icons.spa_rounded, color: _primaryMaroon),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _darkCharcoal,
                              ),
                            ),
                            if (desc.isNotEmpty)
                              Text(
                                desc,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  '₹$price',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _primaryMaroon,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '• ${isHi ? "उपलब्ध" : "Qty"}: $maxQty',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (qty == 0)
                        ElevatedButton(
                          onPressed: () => _updateSamagriQty(item, 1),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryMaroon,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            minimumSize: Size.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            isHi ? '+ चुनें' : '+ Add',
                            style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBF9F5),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _cardBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove, size: 16, color: _primaryMaroon),
                                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                padding: EdgeInsets.zero,
                                onPressed: () => _updateSamagriQty(item, -1),
                              ),
                              Text(
                                '$qty',
                                style: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add, size: 16, color: _primaryMaroon),
                                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                padding: EdgeInsets.zero,
                                onPressed: qty >= maxQty ? null : () => _updateSamagriQty(item, 1),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildBookingSummaryCard() {
    final isHi = LocaleService().isHindi;
    final templeName = _selectedTempleName ??
        (_popularTemples.isNotEmpty
            ? _popularTemples.first['name']?.toString() ?? 'Sacred Mandir'
            : 'Sacred Mandir');
    final totalInt = _samagriTotal.toInt();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9ED),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _accentYellow, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isHi ? 'चढ़ावा बुकिंग सारांश' : 'Chadava Booking Summary',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _primaryMaroon,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${isHi ? "मंदिर" : "Mandir"}: $templeName',
            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          ..._selectedSamagriItems.map((s) {
            final name = isHi && s['name_hi'] != null && s['name_hi'].toString().isNotEmpty
                ? s['name_hi'].toString()
                : (s['name']?.toString() ?? s['title']?.toString() ?? '');
            final qty = s['chosen_qty'];
            final sub = ((s['subtotal'] as num?)?.toDouble() ?? 0.0).toInt();
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '$name × $qty',
                      style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade800),
                    ),
                  ),
                  Text(
                    '₹$sub',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _darkCharcoal,
                    ),
                  ),
                ],
              ),
            );
          }),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isHi ? 'कुल राशि' : 'Final Amount',
                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade700),
                  ),
                  Text(
                    '₹$totalInt',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _primaryMaroon,
                    ),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: () {
                  final first = _selectedSamagriItems.first;
                  final summaryTitle = _selectedSamagriItems
                      .map((s) => '${s['name'] ?? s['title']} x${s['chosen_qty']}')
                      .join(', ');
                  _openBookingModal({
                    'id': first['id'] ?? 'samagri_booking',
                    'title': summaryTitle,
                    'name': summaryTitle,
                    'location': templeName,
                    'price': totalInt,
                    'asset': first['image_url'] ?? AppConstants.chadavaTempleKashiAsset,
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryMaroon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  isHi ? 'चढ़ावा बुक करें →' : 'Book Chadava →',
                  style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 1. Unified Mandirm Header (same header across entire app)
  Widget _buildTopAppBar() {
    return MandirmHeader(
      trailing: GestureDetector(
        onTap: _openMyOrders,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0xFFDECDB4),
              width: 1,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C000000),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(
                Icons.shopping_cart_outlined,
                color: _primaryMaroon,
                size: 19,
              ),
              if (_cartCount > 0)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: const BoxDecoration(
                      color: Color(0xFFD32F2F),
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                    child: Text(
                      '$_cartCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 2. Hero Banner: Offer Chadava From Home
  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
          // Banner Image
          AspectRatio(
            aspectRatio: 1200 / 421,
            child: AppImage.asset(
              AppConstants.chadhawaBannerAsset,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: Container(
                height: 160,
                color: const Color(0xFFFFF9ED),
                child: Center(
                  child: Text(
                    LocaleService().isHindi
                        ? 'घर बैठे पवित्र चढ़ावा अर्पित करें'
                        : 'Offer Chadava From Home',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'Headway', 
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _primaryMaroon,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Touch area on "Offer Now →" button region
          Positioned(
            left: 20,
            bottom: 28,
            child: GestureDetector(
              onTap: () {
                _openBookingModal(_popularChadavas[0]);
              },
              child: Container(
                width: 120,
                height: 36,
                color: Colors.transparent,
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  /// 3. Trust Badges Row (Safe & Secure, Authentic Temples, Instant Photos/Videos)
  Widget _buildTrustBadgesRow() {
    final isHi = LocaleService().isHindi;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildTrustBadgeItem(
            Icons.verified_user_outlined,
            isHi ? 'सुरक्षित एवं\nविश्वसनीय' : 'Safe & Secure\nOfferings',
            onTap: () => _openTrustInfoSheet(0),
          ),
          _buildTrustBadgeItem(
            Icons.spa_outlined,
            isHi ? 'प्रामाणिक मंदिर\nएवं पुजारी' : 'Authentic Temples\n& Priests',
            onTap: () => _openTrustInfoSheet(1),
          ),
          _buildTrustBadgeItem(
            Icons.video_camera_back_outlined,
            isHi ? 'अभिमंत्रित महाप्रसाद\nव पावन रक्षा सूत्र' : 'Sanctified Prasad\n& Raksha Sutra',
            onTap: () => _openTrustInfoSheet(2),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustBadgeItem(IconData icon, String text, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _primaryMaroon, size: 16),
          const SizedBox(width: 5),
          Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: _darkCharcoal,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  /// 4. Horizontal Categories Row (7 Circular Items)
  Widget _buildCategoryRow() {
    return Container(
      height: 94,
      margin: const EdgeInsets.only(top: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final bool isSelected = _selectedCategoryIndex == index;

          return GestureDetector(
            onTap: () {
              setState(() => _selectedCategoryIndex = index);
            },
            child: Container(
              width: 58,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  // Circular Icon
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? const Color(0xFFC62828) : Colors.transparent,
                        width: 2.0,
                      ),
                    ),
                    child: cat['isGridIcon'] == true
                        ? Container(
                            decoration: const BoxDecoration(
                              color: Color(0xFFC62828),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.grid_view_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          )
                        : ClipOval(
                            child: AppImage.asset(
                              cat['asset'] as String,
                              fit: BoxFit.cover,
                              errorWidget: Container(
                                color: const Color(0xFFFFF3E0),
                                child: const Icon(Icons.circle,
                                    color: _primaryMaroon, size: 20),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 5),

                  // Label
                  Expanded(
                    child: Text(
                      cat['title'] as String,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? const Color(0xFFC62828) : _darkCharcoal,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 5. Popular Chadava Section
  Widget _buildPopularChadavaSection(List<Map<String, dynamic>> chadavas) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleService().isHindi ? 'लोकप्रिय चढ़ावा' : 'Popular Chadava',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _primaryMaroon,
                ),
              ),
              GestureDetector(
                onTap: _openAllPopularChadavasSheet,
                child: Row(
                  children: [
                    Text(
                      LocaleService().isHindi ? 'सभी देखें' : 'View All',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _primaryMaroon,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_forward_rounded,
                        size: 13, color: _primaryMaroon),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Horizontal List of 3 Popular Chadava Cards
        SizedBox(
          height: 228,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: chadavas.length,
            itemBuilder: (context, index) {
              final item = chadavas[index];

              return GestureDetector(
                onTap: () => _openBookingModal(item),
                child: Container(
                width: 175,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _cardBorder, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.brown.withAlpha(12),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image with Most Popular Badge
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(10)),
                          child: AppImage.asset(
                            item['asset'] as String,
                            width: double.infinity,
                            height: 104,
                            fit: BoxFit.cover,
                            errorWidget: Container(
                              height: 104,
                              color: const Color(0xFFFAFAFA),
                              child: const Icon(Icons.temple_hindu,
                                  color: Colors.grey, size: 36),
                            ),
                          ),
                        ),
                        if (item['isMostPopular'] == true)
                          Positioned(
                            top: 6,
                            left: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD54F),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                LocaleService().isHindi ? 'सर्वाधिक लोकप्रिय' : 'Most Popular',
                                style: GoogleFonts.poppins(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF332000),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),

                    // Details
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (LocaleService().isHindi ? item['title_hi'] : null) as String? ??
                                item['title'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _darkCharcoal,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded,
                                  size: 11, color: Color(0xFF757575)),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  (LocaleService().isHindi ? item['location_hi'] : null) as String? ??
                                      item['location'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 9.5,
                                    color: const Color(0xFF757575),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded,
                                  size: 13, color: Color(0xFFFFB300)),
                              const SizedBox(width: 2),
                              Text(
                                '${item['rating']} (${item['reviews']})',
                                style: GoogleFonts.poppins(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF616161),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // Price & Offer Now Button Row
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '₹ ${item['price']}',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: _darkCharcoal,
                            ),
                          ),
                          SizedBox(
                            height: 28,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF8E161B),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              onPressed: () => _openBookingModal(item),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    LocaleService().isHindi ? 'चढ़ावा अर्पित करें' : 'Offer Now',
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.arrow_forward_rounded,
                                      size: 11),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          ),
        ),
      ],
    );
  }

  /// 6. Types of Chadava Section (6 Offering Types)
  Widget _buildTypesOfChadavaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleService().isHindi ? 'चढ़ावा के प्रकार' : 'Types of Chadava',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _primaryMaroon,
                ),
              ),
              GestureDetector(
                onTap: _openAllChadavaTypesSheet,
                child: Row(
                  children: [
                    Text(
                      LocaleService().isHindi ? 'सभी देखें' : 'View All',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _primaryMaroon,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_forward_rounded,
                        size: 13, color: _primaryMaroon),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Horizontal List of 6 Offering Types
        SizedBox(
          height: 112,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _chadavaTypes.length,
            itemBuilder: (context, index) {
              final type = _chadavaTypes[index];

              return GestureDetector(
                onTap: () => _openBookingModal(type),
                child: Container(
                  width: 86,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _cardBorder, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.brown.withAlpha(10),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Image
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(10)),
                        child: Container(
                          width: double.infinity,
                          height: 62,
                          color: const Color(0xFFFAFAFA),
                          child: AppImage.asset(
                            type['asset'] as String,
                            fit: BoxFit.contain,
                            errorWidget: const Icon(
                                Icons.image,
                                color: Colors.grey,
                                size: 24),
                          ),
                        ),
                      ),
                      // Title & Price
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 2, vertical: 3),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                type['title'] as String,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: _darkCharcoal,
                                ),
                              ),
                              Text(
                                type['priceText'] as String,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: _primaryMaroon,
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
            },
          ),
        ),
      ],
    );
  }

  /// 7. Popular Temples Section (5 Temples)
  Widget _buildPopularTemplesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleService().isHindi ? 'प्रसिद्ध मंदिर' : 'Popular Temples',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _primaryMaroon,
                ),
              ),
              GestureDetector(
                onTap: _openAllPopularTemplesSheet,
                child: Row(
                  children: [
                    Text(
                      LocaleService().isHindi ? 'सभी देखें' : 'View All',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _primaryMaroon,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_forward_rounded,
                        size: 13, color: _primaryMaroon),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        if (_popularTemples.isEmpty) const SizedBox(height: 80, child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _primaryMaroon))) else
        SizedBox(
          height: 112,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _popularTemples.length,
            itemBuilder: (context, index) {
              final rawTemple = _popularTemples[index];
              final isHi = LocaleService().isHindi;
              final temple = EntityLocalizer.localizeTemple(rawTemple, isHi);

              return GestureDetector(
                onTap: () => _openBookingModal(temple),
                child: Container(
                  width: 98,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _cardBorder, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.brown.withAlpha(10),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Temple Image
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(10)),
                        child: AppImage.asset(
                          temple['asset'] as String,
                          width: double.infinity,
                          height: 64,
                          fit: BoxFit.cover,
                          errorWidget: Container(
                            height: 64,
                            color: const Color(0xFFFAFAFA),
                            child: const Icon(Icons.temple_hindu,
                                color: Colors.grey, size: 24),
                          ),
                        ),
                      ),
                      // Temple Name & Location
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 2, vertical: 3),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                temple['name'] as String,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: _darkCharcoal,
                                ),
                              ),
                              Text(
                                temple['location'] as String,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 8.5,
                                  color: const Color(0xFF757575),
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
            },
          ),
        ),
      ],
    );
  }

  /// 8. Bottom Promo Banner: Special Chadava Packages
  Widget _buildSpecialPackagesBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: GestureDetector(
          onTap: _openSpecialPackagesSheet,
          child: AppImage.asset(
            AppConstants.chadavaPackagesBannerAsset,
            width: double.infinity,
            fit: BoxFit.cover,
            errorWidget: Container(
              height: 70,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFFD54F)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Icon(Icons.local_fire_department_rounded,
                      color: Color(0xFFE65100), size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleService().isHindi
                              ? 'विशेष चढ़ावा पैकेज'
                              : 'Special Chadava Packages',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _primaryMaroon,
                          ),
                        ),
                        Text(
                          LocaleService().isHindi
                              ? 'परिवार की सुख-शांति एवं समृद्धि हेतु'
                              : 'For family happiness and prosperity',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: Colors.brown.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _accentYellow,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      LocaleService().isHindi
                          ? 'पैकेज देखें →'
                          : 'Explore Packages →',
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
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
