import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/models/user_profile.dart';
import '../../../services/devotee_data_service.dart';
import '../../../services/supabase_service.dart';
import '../../../services/api_service.dart';
import '../../../services/razorpay_service.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../bookings/screens/bookings_screen.dart';
import '../../consultations/screens/consultations_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../pandits/screens/find_pandit_screen.dart';
import '../../shop/screens/prasad_orders_screen.dart';
import '../../common/widgets/mandirm_header.dart';
import '../../../core/l10n/locale_service.dart';
import 'legal_policy_screen.dart';
import 'save_temple_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _devoteeName = '';
  String? _avatarUrl;
  String _gotra = 'Kashyap';
  String _rashi = 'Mesh (Aries)';
  double _walletBalance = 0.0;
  bool _aartiSoundEnabled = true;

  static const Color _primaryMaroon = Color(0xFF7A0C16);
  static const Color _darkCharcoal = Color(0xFF1E1E1E);
  static const Color _cardBorder = Color(0xFFEFE6D8);
  static const Color _accentYellow = Color(0xFFFDCB06);

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final user = SupabaseService().currentUser;
    if (user != null) {
      final googleAvatar = user.userMetadata?['avatar_url']?.toString() ??
          user.userMetadata?['picture']?.toString();
      final googleName = user.userMetadata?['full_name']?.toString() ??
          user.userMetadata?['name']?.toString();

      setState(() {
        _devoteeName = googleName ?? user.userMetadata?['full_name'] ?? 'Devotee';
        _avatarUrl = googleAvatar;
      });

      try {
        final profile = await SupabaseService().fetchUserProfile(user.id);
        if (profile != null && mounted) {
          setState(() {
            if (profile.fullName != null && profile.fullName!.isNotEmpty) {
              _devoteeName = profile.fullName!;
            }
            if (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty) {
              _avatarUrl = profile.avatarUrl;
            }
            if (profile.gotra != null && profile.gotra!.isNotEmpty) {
              _gotra = profile.gotra!;
            }
            if (profile.rashi != null && profile.rashi!.isNotEmpty) {
              _rashi = profile.rashi!;
            }
            if (profile.walletBalance > 0) {
              _walletBalance = profile.walletBalance;
            }
          });
        }
      } catch (_) {}

      // Fetch live wallet balance from backend
      try {
        final walletData = await ApiService().getWalletOverview();
        if (walletData != null && walletData['wallet_balance'] != null && mounted) {
          setState(() {
            _walletBalance = (walletData['wallet_balance'] as num).toDouble();
          });
        }
      } catch (_) {}
    }
  }


  void _editDevoteeProfile() {
    final isHi = LocaleService().isHindi;
    final nameCtrl = TextEditingController(text: _devoteeName);
    final gotraCtrl = TextEditingController(text: _gotra);
    final rashiCtrl = TextEditingController(text: _rashi);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isHi ? 'भक्त प्रोफ़ाइल संपादित करें' : 'Edit Devotee Profile',
          style: TextStyle(fontFamily: 'Headway', 
            fontWeight: FontWeight.w700,
            color: _primaryMaroon,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: isHi ? 'पूरा नाम' : 'Full Name',
                  prefixIcon: const Icon(Icons.person_outline, color: _primaryMaroon),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: gotraCtrl,
                decoration: InputDecoration(
                  labelText: isHi ? 'वैदिक गोत्र' : 'Vedic Gotra',
                  prefixIcon: const Icon(Icons.family_restroom_rounded, color: _primaryMaroon),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: rashiCtrl,
                decoration: InputDecoration(
                  labelText: isHi ? 'राशि' : 'Zodiac / Rashi',
                  prefixIcon: const Icon(Icons.stars_rounded, color: _primaryMaroon),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isHi ? 'रद्द करें' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryMaroon,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              final newName = nameCtrl.text.trim().isEmpty ? 'Devotee' : nameCtrl.text.trim();
              final newGotra = gotraCtrl.text.trim().isEmpty ? 'Kashyap' : gotraCtrl.text.trim();
              final newRashi = rashiCtrl.text.trim().isEmpty ? 'Mesh (Aries)' : rashiCtrl.text.trim();

              setState(() {
                _devoteeName = newName;
                _gotra = newGotra;
                _rashi = newRashi;
              });

              final user = SupabaseService().currentUser;
              if (user != null) {
                SupabaseService().saveUserProfile(UserProfile(
                  id: user.id,
                  fullName: newName,
                  gotra: newGotra,
                  rashi: newRashi,
                  avatarUrl: _avatarUrl,
                  email: user.email,
                  phoneNumber: user.phone,
                )).catchError((_) => UserProfile(id: user.id));
              }

              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isHi ? 'प्रोफ़ाइल सफलतापूर्वक अपडेट की गई!' : 'Devotee profile updated successfully!'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            child: Text(isHi ? 'विवरण सहेजें' : 'Save Details'),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut() {
    final isHi = LocaleService().isHindi;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isHi ? '${AppConstants.appName} से लॉग आउट करें?' : 'Sign Out from ${AppConstants.appName}?',
          style: TextStyle(fontFamily: 'Headway', 
            fontWeight: FontWeight.w700,
            color: _primaryMaroon,
          ),
        ),
        content: Text(
          isHi
              ? 'अपनी पूजा, बुकिंग और पवित्र आदेशों तक पहुंचने के लिए आपको पुनः लॉगिन करना होगा।'
              : 'You will need to sign in again to access your live pujas, bookings and sacred orders.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isHi ? 'लॉग इन रहें' : 'Stay Signed In'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryMaroon,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
              context.read<AuthBloc>().add(const SignOutEvent());
              context.go('/login');
            },
            child: Text(isHi ? 'लॉग आउट' : 'Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService().locale,
      builder: (context, locale, _) {
        final user = SupabaseService().currentUser;
        final data = DevoteeDataService();
        final isHi = LocaleService().isHindi;

        return Scaffold(
      backgroundColor: const Color(0xFFFBF8F3),
      body: Column(
        children: [
          MandirmHeader(
            trailing: IconButton(
              icon: const Icon(Icons.edit_outlined, color: _primaryMaroon, size: 21),
              tooltip: isHi ? 'प्रोफ़ाइल संपादित करें' : 'Edit Profile',
              onPressed: _editDevoteeProfile,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Devotee Profile Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.brown.withAlpha(10),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF8B2B2B),
                          border: Border.all(color: _accentYellow, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(20),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                              ? Image.network(
                                  _avatarUrl!,
                                  width: 84,
                                  height: 84,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Icon(
                                      Icons.person,
                                      color: Color(0xFFFFE0B2),
                                      size: 48,
                                    ),
                                  ),
                                )
                              : const Center(
                                  child: Icon(
                                    Icons.person,
                                    color: Color(0xFFFFE0B2),
                                    size: 48,
                                  ),
                                ),
                        ),
                      ),
                      InkWell(
                        onTap: _editDevoteeProfile,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: _primaryMaroon,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _devoteeName,
                    style: TextStyle(fontFamily: 'Headway', 
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: _darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (user?.email != null)
                    Text(user!.email!, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600)),
                  if (user?.phone != null)
                    Text(user!.phone!, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600)),
                  const SizedBox(height: 14),

                  // Gotra & Rashi Badges
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF9ED),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFFE0B2)),
                        ),
                        child: Row(
                          children: [
                            const Text('🕉️', style: TextStyle(fontSize: 11)),
                            const SizedBox(width: 4),
                            Text(
                              isHi ? 'गोत्र: $_gotra' : 'Gotra: $_gotra',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF7A4A00),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFFCC80)),
                        ),
                        child: Row(
                          children: [
                            const Text('⭐', style: TextStyle(fontSize: 11)),
                            const SizedBox(width: 4),
                            Text(
                              isHi ? 'राशि: $_rashi' : 'Rashi: $_rashi',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFC65100),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Sacred Mandirm Wallet Card (1 Rupee = 1 Wallet Rupee)
            _buildWalletCard(isHi),

            const SizedBox(height: 16),

            // Devotional Activity Quick Stats (Pujas, Astro, Orders)
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const BookingsScreen())),
                    child: _buildStatCard(
                      isHi ? 'पूजा' : 'Pujas',
                      '${data.bookings.length}',
                      isHi ? 'बुक की गई' : 'Booked',
                      Icons.spa_outlined,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const ConsultationsScreen())),
                    child: _buildStatCard(
                      isHi ? 'ज्योतिष' : 'Astro',
                      '${data.consultations.length}',
                      isHi ? 'परामर्श' : 'Sessions',
                      Icons.brightness_7_outlined,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const PrasadOrdersScreen())),
                    child: _buildStatCard(
                      isHi ? 'ऑर्डर' : 'Orders',
                      '${data.prasadOrders.length}',
                      isHi ? 'पवित्र' : 'Sacred',
                      Icons.shopping_bag_outlined,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Navigation Section
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _cardBorder),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.local_fire_department_rounded, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'पंडित खोजें' : 'Find Pandit',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      isHi ? 'गृह व मंदिर अनुष्ठान हेतु वैदिक आचार्य बुक करें' : 'Book verified Vedic Pandits for home & temple rituals',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const FindPanditScreen())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.spa_rounded, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'मेरी पूजा बुकिंग' : 'My Puja Bookings',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      isHi ? 'सक्रिय संकल्प, प्रमाण पत्र एवं रिकॉर्डिंग' : 'Active sankalps, certificates & recordings',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const BookingsScreen())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.brightness_7_rounded, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'ज्योतिष परामर्श' : 'Astrology Consultations',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      isHi ? 'पिछले सत्र, उपाय एवं कॉल रिकॉर्डिंग' : 'Past sessions, remedies & call recordings',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const ConsultationsScreen())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.local_shipping_outlined, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'मेरे पवित्र ऑर्डर एवं चढ़ावा' : 'My Sacred Orders & Chadava',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      isHi ? 'प्रसाद डिलीवरी और वीडियो क्लिप ट्रैक करें' : 'Track BlueDart courier delivery & clips',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const PrasadOrdersScreen())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.notifications_none_rounded, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'दिव्य सूचनाएं' : 'Divine Notifications',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      isHi ? 'आरती अलर्ट, ऑर्डर स्थिति और बुकिंग अपडेट' : 'Aarti alerts, order status & booking updates',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.volunteer_activism_outlined, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'मंदिर संरक्षण (Save Temple)' : 'Save Temple',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      isHi
                          ? 'प्राचीन मंदिरों के जीर्णोद्धार व सेवा हेतु दान करें'
                          : 'Donate to restore & preserve sacred temples',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SaveTempleScreen()),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.edit_outlined, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'भक्त विवरण बदलें' : 'Edit Devotee Details',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      isHi ? 'नाम, गोत्र और पारिवारिक संकल्प नाम बदलें' : 'Change name, gotra and family sankalp names',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: _editDevoteeProfile,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Preferences Section
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _cardBorder),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(
                      isHi ? 'आरती घंटी व शंख ध्वनि' : 'Aarti Bell & Shankh Sound',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    subtitle: Text(
                      isHi ? 'पूजा व आरती के दौरान मधुर ध्वनियां' : 'Devotional chimes during puja & aarti',
                      style: const TextStyle(fontSize: 11),
                    ),
                    secondary: const Icon(Icons.notifications_active_outlined, color: _primaryMaroon),
                    value: _aartiSoundEnabled,
                    activeThumbColor: _primaryMaroon,
                    onChanged: (val) => setState(() => _aartiSoundEnabled = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Legal, Policies & Help Section
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _cardBorder),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.description_outlined, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'नियम एवं शर्तें' : 'Terms & Conditions',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LegalPolicyScreen(policyType: PolicyType.terms)),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'गोपनीयता नीति' : 'Privacy Policy',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LegalPolicyScreen(policyType: PolicyType.privacy)),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.currency_rupee_rounded, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'रिफंड एवं रद्दीकरण नीति' : 'Refund & Cancellation Policy',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LegalPolicyScreen(policyType: PolicyType.refund)),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.shield_outlined, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'बाल सुरक्षा मानक' : 'Child Safety Standards',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LegalPolicyScreen(policyType: PolicyType.childSafety)),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.support_agent_rounded, color: _primaryMaroon),
                    title: Text(
                      isHi ? 'सहायता एवं संपर्क' : 'Help & Support',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LegalPolicyScreen(policyType: PolicyType.help)),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Sign Out Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryMaroon,
                  side: const BorderSide(color: _primaryMaroon, width: 1.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(
                  isHi ? '${AppConstants.appName} से लॉग आउट करें' : 'Sign Out from ${AppConstants.appName}',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
                onPressed: _confirmSignOut,
              ),
            ),

            const SizedBox(height: 24),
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

  Widget _buildStatCard(String title, String count, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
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
      child: Column(
        children: [
          Icon(icon, color: _primaryMaroon, size: 22),
          const SizedBox(height: 6),
          Text(
            count,
            style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: _darkCharcoal),
          ),
          Text(
            '$title $label',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletCard(bool isHi) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7A0C16), Color(0xFF4A050B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _accentYellow.withAlpha(120), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _primaryMaroon.withAlpha(40),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.withAlpha(50),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.amber.shade300.withAlpha(100)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.stars_rounded, color: Colors.amber, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      isHi ? '1 रुपया = 1 वॉलेट रुपया' : '₹1 INR = 1 Wallet Rupee',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.amber.shade200,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => _openRechargeWalletSheet(isHi),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade400,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(30),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_card_rounded, color: Color(0xFF5A080F), size: 14),
                      const SizedBox(width: 5),
                      Text(
                        isHi ? 'रिचार्ज करें' : 'Recharge',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF5A080F),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isHi ? 'पवित्र मंदिरम् वॉलेट' : 'Sacred Mandirm Wallet',
                    style: TextStyle(fontFamily: 'Headway', 
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isHi
                        ? 'लाइव पूजा व ज्योतिष में 1-क्लिक बुकिंग'
                        : 'Instant 1-tap Puja & Astro Bookings',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.white.withAlpha(200),
                    ),
                  ),
                ],
              ),
              Text(
                '₹${_walletBalance.toStringAsFixed(0)}',
                style: GoogleFonts.poppins(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.amber.shade300,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isHi ? 'त्वरित पैक:' : 'Quick Packs:',
                style: GoogleFonts.poppins(fontSize: 11, color: Colors.white70),
              ),
              Wrap(
                spacing: 6,
                children: [250, 500, 1000].map((amt) {
                  return InkWell(
                    onTap: () => _openRechargeWalletSheet(isHi, initialAmount: amt),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(25),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white30),
                      ),
                      child: Text(
                        '+₹$amt',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openRechargeWalletSheet(bool isHi, {int? initialAmount}) {
    int selectedAmount = initialAmount ?? 500;
    final customCtrl = TextEditingController();
    bool isProcessing = false;

    final presets = [100, 250, 500, 1000, 2100, 5100];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final activeAmt = customCtrl.text.isNotEmpty
                ? (int.tryParse(customCtrl.text) ?? 0)
                : selectedAmount;

            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.account_balance_wallet_rounded, color: _primaryMaroon, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              isHi ? 'पवित्र वॉलेट रिचार्ज' : 'Sacred Wallet Recharge',
                              style: TextStyle(fontFamily: 'Headway', 
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: _primaryMaroon,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF9ED),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFFE0B2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.verified_outlined, color: Color(0xFF8B5E00), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isHi
                                  ? 'समान मूल्य गारंटी: 1 रुपया = 1 वॉलेट रुपया\n(कोई अतिरिक्त शुल्क या कटौती नहीं)'
                                  : 'Parity Guarantee: ₹1 INR = 1 Wallet Rupee\n(Zero gateway fees or deductions)',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF8B5E00),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isHi ? 'दक्षिणा राशि चुनें:' : 'Select Recharge Amount:',
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: presets.map((amt) {
                        final isSelected = customCtrl.text.isEmpty && selectedAmount == amt;
                        return InkWell(
                          onTap: () {
                            setSheetState(() {
                              customCtrl.clear();
                              selectedAmount = amt;
                            });
                          },
                          child: Container(
                            width: (MediaQuery.of(context).size.width - 60) / 3,
                            height: 58,
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFFFF0F1) : const Color(0xFFFAFAFA),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? _primaryMaroon : Colors.grey.shade300,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Center(
                                  child: Text(
                                    '₹$amt',
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected ? _primaryMaroon : _darkCharcoal,
                                    ),
                                  ),
                                ),
                                if (amt == 500)
                                  Positioned(
                                    top: -8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: _primaryMaroon,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        isHi ? 'लोकप्रिय' : 'Popular',
                                        style: GoogleFonts.poppins(
                                          fontSize: 8.5,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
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
                        labelText: isHi ? 'या अन्य राशि दर्ज करें (₹)' : 'Or enter custom amount (₹)',
                        prefixIcon: const Icon(Icons.currency_rupee, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F5F0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isHi ? 'वॉलेट में जुड़ेगा:' : 'Credited to Wallet:',
                            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                          Text(
                            '+ $activeAmt Wallet Rupees',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.green.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryMaroon,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: (isProcessing || activeAmt < 10)
                            ? null
                            : () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final nav = Navigator.of(ctx);
                                setSheetState(() => isProcessing = true);
                                try {
                                  // Open Native Razorpay Checkout with Railway backend order
                                  final payResult = await RazorpayService().openPayment(
                                    amount: activeAmt.toDouble(),
                                    referenceType: 'wallet_recharge',
                                    referenceId: 'wrecharge_${DateTime.now().millisecondsSinceEpoch}',
                                    description: 'Sacred Wallet Recharge (₹$activeAmt)',
                                    devoteeName: _devoteeName,
                                    isWalletRecharge: true,
                                  );

                                  if (!payResult.isSuccess) {
                                    setSheetState(() => isProcessing = false);
                                    if (mounted && payResult.errorMessage != null) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(payResult.errorMessage!),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                    return;
                                  }

                                  final updatedBal = payResult.updatedWalletBalance ??
                                      (_walletBalance + activeAmt);

                                  if (mounted) {
                                    setState(() => _walletBalance = updatedBal);

                                    final curUser = SupabaseService().currentUser;
                                    if (curUser != null) {
                                      SupabaseService().saveUserProfile(UserProfile(
                                        id: curUser.id,
                                        fullName: _devoteeName,
                                        gotra: _gotra,
                                        rashi: _rashi,
                                        avatarUrl: _avatarUrl,
                                        walletBalance: updatedBal,
                                      )).catchError((_) => UserProfile(id: curUser.id));
                                    }

                                    nav.pop();

                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          isHi
                                              ? '🎉 ₹$activeAmt पावन वॉलेट में जोड़े गए! (1 रुपया = 1 वॉलेट रुपया)'
                                              : '🎉 ₹$activeAmt credited to Sacred Wallet! (1 Rupee = 1 Wallet Rupee)',
                                        ),
                                        backgroundColor: AppColors.success,
                                        duration: const Duration(seconds: 4),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  setSheetState(() => isProcessing = false);
                                  if (mounted) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(isHi ? 'रिचार्ज विफल: $e' : 'Recharge failed: $e'),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                  }
                                }
                              },
                        child: isProcessing
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.lock_outline, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    isHi ? '₹$activeAmt रेज़रपे द्वारा भुगतान करें' : 'Pay ₹$activeAmt via Razorpay',
                                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    SizedBox(height: MediaQuery.of(ctx).padding.bottom + 4),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

