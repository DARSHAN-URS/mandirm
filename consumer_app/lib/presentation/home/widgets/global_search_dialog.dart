import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/entity_localizer.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../services/api_service.dart';

class GlobalSearchDialog extends StatefulWidget {
  final Function(int tabIndex, String? filter) onSelect;
  const GlobalSearchDialog({super.key, required this.onSelect});

  @override
  State<GlobalSearchDialog> createState() => _GlobalSearchDialogState();
}

class _GlobalSearchDialogState extends State<GlobalSearchDialog> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  final List<Map<String, dynamic>> _catalog = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLiveCatalog();
  }

  Future<void> _loadLiveCatalog() async {
    try {
      final futures = await Future.wait([
        ApiService().getTemples(),
        ApiService().getPujas(),
        ApiService().getAstrologers(),
        ApiService().getChadhawaOfferings(),
        ApiService().getChadhawaEvents(activeOnly: true),
        ApiService().getProducts(),
      ]);
      final temples = futures[0];
      final pujas = futures[1];
      final astros = futures[2];
      final chadhawas = futures[3];
      final chadhawaEvents = futures[4];
      final products = futures[5];

      final List<Map<String, dynamic>> items = [];

      for (final t in temples) {
        final en = EntityLocalizer.localizeTemple(t, false);
        final hi = EntityLocalizer.localizeTemple(t, true);
        items.add({
          'title': en['name']?.toString() ?? 'Sacred Mandir',
          'title_hi': hi['name']?.toString() ?? '',
          'subtitle': '${en['city'] ?? ''} • ${en['deity'] ?? 'Devotion'}',
          'subtitle_hi': '${hi['city'] ?? ''} • ${hi['deity'] ?? ''}',
          'type': 'Mandir',
          'type_hi': 'मंदिर',
          'icon': '🛕',
          'tab': 1,
        });
      }
      for (final p in pujas) {
        final en = EntityLocalizer.localizePuja(p, false);
        final hi = EntityLocalizer.localizePuja(p, true);
        items.add({
          'title': en['title']?.toString() ?? 'Vedic Puja Ritual',
          'title_hi': hi['title']?.toString() ?? '',
          'subtitle': '₹${p['price'] ?? 1100} • ${en['mandir'] ?? 'Temple Sanctum'}',
          'subtitle_hi': '₹${p['price'] ?? 1100} • ${hi['mandir'] ?? ''}',
          'type': 'Puja',
          'type_hi': 'पूजा',
          'icon': '🔥',
          'tab': 1,
        });
      }
      for (final a in astros) {
        final en = EntityLocalizer.localizeAstrologer(a, false);
        final hi = EntityLocalizer.localizeAstrologer(a, true);
        items.add({
          'title': en['name']?.toString() ?? 'Vedic Astrologer',
          'title_hi': hi['name']?.toString() ?? '',
          'subtitle': '${en['specialties'] ?? 'Vedic Astrology'} • ${en['price'] ?? '₹15/min'}',
          'subtitle_hi': '${hi['specialties'] ?? ''} • ${hi['price'] ?? ''}',
          'type': 'Astrologer',
          'type_hi': 'ज्योतिषी',
          'icon': '🧘‍♂️',
          'tab': 2,
        });
      }
      for (final ev in chadhawaEvents) {
        items.add({
          'title': ev['title']?.toString() ?? 'Chadhawa Event',
          'title_hi': ev['title_hi']?.toString() ?? '',
          'subtitle': '${ev['temple_name'] ?? 'Sacred Temple'} • ${ev['event_date'] ?? 'Special Seva'}',
          'subtitle_hi': ev['temple_name']?.toString() ?? '',
          'type': 'Chadhawa',
          'type_hi': 'चढ़ावा',
          'icon': '🌸',
          'tab': 3,
        });
      }
      for (final c in chadhawas) {
        final en = EntityLocalizer.localizeChadhawa(c, false);
        final hi = EntityLocalizer.localizeChadhawa(c, true);
        items.add({
          'title': en['title']?.toString() ?? 'Sacred Chadhawa',
          'title_hi': hi['title']?.toString() ?? '',
          'subtitle': '₹${c['price'] ?? 251} • ${en['location'] ?? 'Temple Sanctum'}',
          'subtitle_hi': '₹${c['price'] ?? 251} • ${hi['location'] ?? ''}',
          'type': 'Chadhawa',
          'type_hi': 'चढ़ावा',
          'icon': '🪔',
          'tab': 3,
        });
      }
      for (final prod in products) {
        final en = EntityLocalizer.localizeProduct(prod, false);
        final hi = EntityLocalizer.localizeProduct(prod, true);
        items.add({
          'title': en['title']?.toString() ?? 'Sacred Samagri',
          'title_hi': hi['title']?.toString() ?? '',
          'subtitle': '₹${prod['price'] ?? 199} • ${en['subtitle'] ?? 'Puja Store'}',
          'subtitle_hi': '₹${prod['price'] ?? 199} • ${hi['subtitle'] ?? ''}',
          'type': 'Puja Store',
          'type_hi': 'पूजा स्टोर',
          'icon': '🛒',
          'tab': 4,
        });
      }

      // Built-in / hardcoded Chadhawa offerings & Festival Specials so they always appear in search
      const builtInItems = [
        {'title': 'Flower Offering', 'title_hi': 'पुष्प अर्पण', 'subtitle': 'From ₹51 • Fresh fragrant garlands & flowers', 'subtitle_hi': '₹51 से • पवित्र ताजे पुष्प व सुगंधित माला', 'type': 'Chadhawa', 'type_hi': 'चढ़ावा', 'icon': '🌺', 'tab': 3},
        {'title': 'Coconut Offering', 'title_hi': 'श्रीफल अर्पण', 'subtitle': 'From ₹101 • Auspicious sacred coconut', 'subtitle_hi': '₹101 से • शुभ कार्य सिद्धि हेतु पवित्र श्रीफल', 'type': 'Chadhawa', 'type_hi': 'चढ़ावा', 'icon': '🥥', 'tab': 3},
        {'title': 'Sweet Offering', 'title_hi': 'मिष्ठान अर्पण', 'subtitle': 'From ₹151 • Sanctified modak, peda & bhog sweets', 'subtitle_hi': '₹151 से • पवित्र मोदक, पेड़ा व माखन भोग', 'type': 'Chadhawa', 'type_hi': 'चढ़ावा', 'icon': '🍬', 'tab': 3},
        {'title': 'Ghee Lamp', 'title_hi': 'घृत दीप अर्पण', 'subtitle': 'From ₹51 • Akhand pure cow ghee deepam', 'subtitle_hi': '₹51 से • अखंड ज्योति व देशी घी का दीपक', 'type': 'Chadhawa', 'type_hi': 'चढ़ावा', 'icon': '🪔', 'tab': 3},
        {'title': 'Rudraksha Mala', 'title_hi': 'रुद्राक्ष माला', 'subtitle': 'From ₹251 • Consecrated 5-mukhi holy rudraksha mala', 'subtitle_hi': '₹251 से • पंचमुखी सिद्ध रुद्राक्ष माला अर्पण', 'type': 'Chadhawa', 'type_hi': 'चढ़ावा', 'icon': '📿', 'tab': 3},
        {'title': 'Navratri Special Puja Samagri', 'title_hi': 'नवरात्रि विशेष पूजा सामग्री', 'subtitle': 'Festival Specials • Puja Store', 'subtitle_hi': 'उत्सव विशेष • पूजा स्टोर', 'type': 'Puja Store', 'type_hi': 'पूजा स्टोर', 'icon': '🛒', 'tab': 4},
        {'title': 'Diwali Puja & Decoration Items', 'title_hi': 'दीपावली पूजा एवं सजावट सामग्री', 'subtitle': 'Festival Specials • Puja Store', 'subtitle_hi': 'उत्सव विशेष • पूजा स्टोर', 'type': 'Puja Store', 'type_hi': 'पूजा स्टोर', 'icon': '🛒', 'tab': 4},
        {'title': 'Mahashivratri Special Puja Samagri', 'title_hi': 'महाशिवरात्रि विशेष पूजा सामग्री', 'subtitle': 'Festival Specials • Puja Store', 'subtitle_hi': 'उत्सव विशेष • पूजा स्टोर', 'type': 'Puja Store', 'type_hi': 'पूजा स्टोर', 'icon': '🛒', 'tab': 4},
      ];
      items.addAll(builtInItems);

      if (mounted) {
        setState(() {
          _catalog.clear();
          _catalog.addAll(items);
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService().locale,
      builder: (context, locale, _) {
        final isHi = locale == LocaleService.hi;
        final results = _catalog.where((item) {
          final q = _query.trim().toLowerCase();
          if (q.isEmpty) return true;
          final hay = [
            item['title']?.toString() ?? '',
            item['title_hi']?.toString() ?? '',
            item['subtitle']?.toString() ?? '',
            item['subtitle_hi']?.toString() ?? '',
            item['type']?.toString() ?? '',
            item['type_hi']?.toString() ?? '',
          ].join(' ').toLowerCase();
          return hay.contains(q);
        }).toList();

        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Input Field
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        autofocus: true,
                        onChanged: (val) => setState(() => _query = val),
                        decoration: InputDecoration(
                          hintText: isHi ? 'मंदिर, पूजा, ज्योतिषी, चढ़ावा, स्टोर खोजें...' : 'Search Mandirs, Pujas, Astrologers, Store...',
                          hintStyle: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMutedLight),
                          prefixIcon: const Icon(Icons.search, color: AppColors.saffronPrimary),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.saffronPrimary,
                          ),
                        )
                      : results.isEmpty
                          ? Center(
                              child: Text(
                                isHi ? 'कोई मंदिर, पूजा या ज्योतिषी नहीं मिला' : 'No matching Mandirs, Pujas or Astrologers found',
                                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                              ),
                            )
                          : ListView.separated(
                              itemCount: results.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, i) {
                                final r = results[i];
                                final displayTitle = (isHi && (r['title_hi']?.toString().isNotEmpty == true))
                                    ? r['title_hi'].toString()
                                    : (r['title']?.toString() ?? '');
                                final displaySubtitle = (isHi && (r['subtitle_hi']?.toString().isNotEmpty == true))
                                    ? r['subtitle_hi'].toString()
                                    : (r['subtitle']?.toString() ?? '');
                                final displayType = (isHi && (r['type_hi']?.toString().isNotEmpty == true))
                                    ? r['type_hi'].toString()
                                    : (r['type']?.toString() ?? '');
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  leading: CircleAvatar(
                                    backgroundColor: AppColors.warmCream,
                                    child: Text(r['icon'] as String, style: const TextStyle(fontSize: 20)),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          displayTitle,
                                          style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.saffronLight.withAlpha(50),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          displayType,
                                          style: GoogleFonts.poppins(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.saffronDark),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    displaySubtitle,
                                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600),
                                  ),
                                  trailing: const Icon(Icons.arrow_forward_ios, size: 12),
                                  onTap: () {
                                    Navigator.pop(context);
                                    widget.onSelect(r['tab'] as int, displayTitle);
                                  },
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
