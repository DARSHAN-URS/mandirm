import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/entity_localizer.dart';
import '../../../core/l10n/google_translate_service.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../services/api_service.dart';
import '../../../services/cart_service.dart';
import '../../../services/devotee_data_service.dart';
import '../../../services/supabase_service.dart';
import '../../../services/razorpay_service.dart';
import 'prasad_orders_screen.dart';
import '../widgets/cart_drawer_sheet.dart';
import '../../common/widgets/mandirm_header.dart';
import '../../common/widgets/app_image.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic>? initialProduct;
  final VoidCallback? onBrowsePujas;

  const ProductDetailScreen({
    super.key,
    this.initialProduct,
    this.onBrowsePujas,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _selectedThumbIndex = 0;
  bool _isFavorited = false;
  int _quantity = 1;
  int _cartCount = 0;

  @override
  void initState() {
    super.initState();
    GoogleTranslateService().version.addListener(_onTranslationUpdate);
  }

  void _onTranslationUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    GoogleTranslateService().version.removeListener(_onTranslationUpdate);
    super.dispose();
  }

  Map<String, dynamic> get _localizedProduct {
    final p = widget.initialProduct ?? {};
    return EntityLocalizer.localizeProduct(p, LocaleService().isHindi);
  }

  String get _productTitle {
    final loc = _localizedProduct;
    return loc['title']?.toString() ?? '';
  }

  int get _productPrice {
    final raw = widget.initialProduct?['price'];
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  int? get _productOriginalPrice {
    final raw = widget.initialProduct?['original_price'] ?? widget.initialProduct?['originalPrice'];
    if (raw == null) return null;
    final val = raw is num ? raw.toInt() : int.tryParse(raw.toString());
    if (val == null || val <= _productPrice) return null;
    return val;
  }

  double get _productRating {
    final raw = widget.initialProduct?['rating'];
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? 4.9;
  }

  int get _productReviews {
    final raw = widget.initialProduct?['reviews_count'] ?? widget.initialProduct?['reviews'];
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  // Primary colors matching reference
  static const Color _primaryMaroon = Color(0xFF7A0C16);
  static const Color _darkCharcoal = Color(0xFF1E1E1E);
  static const Color _accentGold = Color(0xFFFDCB06);
  static const Color _softCream = Color(0xFFFBF8F3);
  static const Color _badgeCream = Color(0xFFFFF9ED);
  static const Color _badgeBorder = Color(0xFFFFE0B2);

  List<String> get _galleryThumbnails {
    final p = widget.initialProduct;
    final primary = (p?['image_url'] ?? p?['asset'] ?? p?['image'] ?? '').toString().trim();
    if (p?['images'] is List && (p!['images'] as List).isNotEmpty) {
      return (p['images'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    if (primary.isNotEmpty) {
      return [primary];
    }
    return [AppConstants.prodRudrakshaAsset];
  }

  void _shareProduct() {
    final isHi = LocaleService().isHindi;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.share_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isHi ? '$_productTitle साझा किया जा रहा है' : 'Sharing $_productTitle',
                style: GoogleFonts.poppins(fontSize: 12),
              ),
            ),
          ],
        ),
        backgroundColor: _primaryMaroon,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openSupportEmailHelp() {
    final isHi = LocaleService().isHindi;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Color(0xFF7B1113),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.mail_outline_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isHi ? 'मंदिरम सहायता केंद्र' : 'Mandirm Support Desk',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    Text(
                      isHi ? 'ऑर्डर एवं उत्पाद सहायता ईमेल' : 'Order & Product Support Email',
                      style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              isHi
                  ? 'ऑर्डर, डिलीवरी या उत्पाद से संबंधित किसी भी प्रश्न के लिए हमें ईमेल करें:'
                  : 'For any queries regarding your order, delivery, or sacred product, write to us at:',
              style: GoogleFonts.poppins(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFD54F)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.email_rounded, color: Color(0xFF7B1113), size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SelectableText(
                      'booking@mandirm.in',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: const Color(0xFF7B1113),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7B1113),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(text: 'booking@mandirm.in'));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isHi
                              ? 'सहायता ईमेल (booking@mandirm.in) कॉपी किया गया!'
                              : 'Support email (booking@mandirm.in) copied!',
                        ),
                        backgroundColor: const Color(0xFF7B1113),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(
                    isHi ? 'ईमेल कॉपी करें (booking@mandirm.in)' : 'Copy Support Email (booking@mandirm.in)',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addToCart() {
    final title = widget.initialProduct?['title'] ?? 'Mahakal Trishul Nandi Pendant';
    final price = widget.initialProduct?['price'] is num
        ? (widget.initialProduct?['price'] as num).toInt()
        : int.tryParse(widget.initialProduct?['price']?.toString() ?? '1149') ?? 1149;
    final image = widget.initialProduct?['image'] ?? widget.initialProduct?['image_url'] ?? '';
    final mandir = widget.initialProduct?['mandir'] ?? 'Ujjain Mahakaleshwar Consecrated';
    final id = widget.initialProduct?['id']?.toString() ?? 'prod_custom';

    for (int i = 0; i < _quantity; i++) {
      CartService().addItem({
        'id': id,
        'title': title,
        'price': price,
        'image': image,
        'mandir': mandir,
      });
    }

    setState(() => _cartCount = CartService().totalCount);

    final isHi = LocaleService().isHindi;
    final displayTitle = widget.initialProduct != null
        ? (EntityLocalizer.localizeProduct(widget.initialProduct!, isHi)['title'] ?? title)
        : title;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isHi
                    ? '$_quantity × $displayTitle पवित्र बैग में जोड़ा गया!'
                    : 'Added $_quantity x $displayTitle to Sacred Bag!',
                style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: isHi ? 'बैग देखें' : 'VIEW BAG',
          textColor: const Color(0xFFFDCB06),
          onPressed: () => CartDrawerSheet.show(context),
        ),
        backgroundColor: _primaryMaroon,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _proceedToCheckout() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final addressController = TextEditingController();
        final unitPrice = widget.initialProduct?['price'] is num
            ? (widget.initialProduct?['price'] as num).toInt()
            : int.tryParse(widget.initialProduct?['price']?.toString() ?? '999') ?? 999;
        final int totalAmount = unitPrice * _quantity;
        final productName = widget.initialProduct?['title'] ?? widget.initialProduct?['name'] ?? 'Sacred Item';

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Sacred Order Checkout 📦',
                    style: TextStyle(fontFamily: 'Headway', 
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _primaryMaroon,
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
                LocaleService().isHindi ? 'डिलीवरी का पता' : 'Delivery Address',
                style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: addressController,
                maxLines: 2,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.location_on_outlined, color: _primaryMaroon),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('$productName ($_quantity item)',
                            style: GoogleFonts.poppins(fontSize: 13)),
                        Text('₹$totalAmount',
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Vedic Consecration & Packing',
                            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade700)),
                        Text('FREE',
                            style: GoogleFonts.poppins(
                                color: AppColors.success, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Doorstep SpeedPost Courier',
                            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade700)),
                        Text('FREE',
                            style: GoogleFonts.poppins(
                                color: AppColors.success, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Payable',
                            style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text('₹$totalAmount',
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: _primaryMaroon)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryMaroon,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    final addr = addressController.text.trim();
                    if (addr.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(LocaleService().isHindi ? 'कृपया डिलीवरी का पता दर्ज करें' : 'Please enter delivery address')),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    final orderId = 'ORD-${DateTime.now().millisecondsSinceEpoch % 100000}';
                    final trackingNo = 'BLUEDART-${DateTime.now().millisecondsSinceEpoch % 9000000}';
                    final itemTitle = widget.initialProduct?['title'] ?? widget.initialProduct?['name'] ?? 'Sacred Item';
                    final itemMandir = widget.initialProduct?['mandir'] ?? 'Mandirm Divine Store';

                    final user = SupabaseService().currentUser;
                    final profile = SupabaseService().currentProfile;
                    final devoteeName = profile?.fullName ??
                        (user?.userMetadata?['full_name'] as String?) ??
                        (user?.userMetadata?['name'] as String?) ??
                        'Devotee';
                    final devoteeGotra = profile?.gotra ?? 'Devotee Gotra';

                    final payRes = await RazorpayService().openPayment(
                      amount: totalAmount.toDouble(),
                      referenceType: 'shop_order',
                      referenceId: orderId,
                      devoteeName: devoteeName,
                      devoteeEmail: user?.email,
                      devoteePhone: profile?.phoneNumber ?? user?.phone,
                      title: 'Mandirm Divine Store',
                      description: 'Consecrated $itemTitle',
                    );

                    if (!payRes.isSuccess) {
                      if (context.mounted && payRes.errorMessage != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(payRes.errorMessage!),
                            backgroundColor: Colors.red.shade800,
                          ),
                        );
                      }
                      return;
                    }

                    DevoteeDataService().addPrasadOrder({
                      'id': orderId,
                      'title': itemTitle,
                      'mandir': itemMandir,
                      'orderDate': 'Today, Just Now',
                      'status': 'Processing',
                      'currentStep': 0,
                      'trackingNumber': trackingNo,
                      'carrier': 'BlueDart Express',
                      'expectedDelivery': 'In 2-3 Days',
                      'address': addr,
                    });

                    DevoteeDataService().addBooking({
                      'id': orderId,
                      'title': itemTitle,
                      'mandir': itemMandir,
                      'date': 'Today, Just Now',
                      'amount': '₹$totalAmount',
                      'status': 'Confirmed',
                      'gotra': devoteeGotra,
                      'devoteeName': devoteeName,
                      'pandit': 'Mandirm Store Sanctum',
                      'prasadTracking': trackingNo,
                      'prasadStatus': 'Processing Consecration',
                    });

                    // Persist to FastAPI backend
                    ApiService().placeOrder({
                      'product_id': widget.initialProduct?['id'] ?? 'prod_custom',
                      'quantity': _quantity,
                      'total_amount': totalAmount,
                      'shipping_address': addressController.text.trim(),
                    }).catchError((e) {
                      debugPrint('[ProductDetailScreen] Backend note: $e');
                      return null;
                    });

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.white),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                  'Order Placed! Holy $itemTitle will be consecrated & shipped.'),
                            ),
                          ],
                        ),
                        action: SnackBarAction(
                          label: 'TRACK',
                          textColor: const Color(0xFFFDCB06),
                          onPressed: _openMyOrders,
                        ),
                        backgroundColor: AppColors.success,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  },
                  child: Text('Confirm Order • Pay ₹$totalAmount',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15)),
                ),
              ),
            ],
          ),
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Top App Bar with back arrow, Mandirm logo, search, cart, overflow menu
            _buildTopAppBar(),

            // 2. Main Scrollable Product Information
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Hero Image with Wishlist & Share buttons
                    _buildHeroImageSection(),

                    // Horizontal Thumbnail strip (shown when multiple images exist)
                    if (_galleryThumbnails.length > 1) _buildThumbnailGallery(),

                    const SizedBox(height: 14),

                    // Product Title & Rating
                    _buildTitleAndRating(),

                    const SizedBox(height: 14),

                    // Pricing, Discount & Support Email Button
                    _buildPriceSection(),

                    const SizedBox(height: 16),

                    // 4 Trust Guarantees (Free Delivery, COD, Easy Returns, Original & Authentic)
                    _buildGuaranteesRow(),

                    const SizedBox(height: 16),

                    // Real Product Description, Benefits, How-To-Use & Specs from Admin Panel
                    _buildProductDetailsAccordion(),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // 3. Sticky Bottom Bar: [- 1 +] [Add to Cart] [Buy Now]
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  /// 1. Unified Mandirm Header (same header across entire app)
  Widget _buildTopAppBar() {
    return MandirmHeader(
      showBackButton: true,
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

  /// 2. Hero Image with Floating Heart & Share buttons
  Widget _buildHeroImageSection() {
    return Container(
      width: double.infinity,
      color: _softCream,
      child: Stack(
        children: [
          // Main Image (AnimatedSwitcher for smooth thumbnail transition)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: AspectRatio(
              key: ValueKey<int>(_selectedThumbIndex),
              aspectRatio: 989 / 553,
              child: AppImage.asset(
                _galleryThumbnails[_selectedThumbIndex],
                width: double.infinity,
                fit: BoxFit.cover,
                errorWidget: const AppImage.asset(
                  AppConstants.mahakalHeroAsset,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          // Floating Action Buttons (Heart Wishlist & Share)
          Positioned(
            top: 14,
            right: 14,
            child: Column(
              children: [
                // Wishlist Button
                GestureDetector(
                  onTap: () {
                    setState(() => _isFavorited = !_isFavorited);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _isFavorited
                              ? 'Saved to Sacred Wishlist ❤️'
                              : 'Removed from Sacred Wishlist',
                          style: GoogleFonts.poppins(fontSize: 12),
                        ),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(240),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      _isFavorited ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: _isFavorited ? Colors.red : const Color(0xFF7A0C16),
                      size: 20,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Share Button
                GestureDetector(
                  onTap: _shareProduct,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(240),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.share_outlined,
                      color: _darkCharcoal,
                      size: 19,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 3. Thumbnail Gallery Strip (7 items)
  Widget _buildThumbnailGallery() {
    return Container(
      height: 60,
      margin: const EdgeInsets.only(top: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _galleryThumbnails.length,
        itemBuilder: (context, index) {
          final isSelected = _selectedThumbIndex == index;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedThumbIndex = index);
            },
            child: Container(
              width: 54,
              height: 54,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected ? _primaryMaroon : const Color(0xFFE5DDD0),
                  width: isSelected ? 2.0 : 1.0,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: AppImage.asset(
                  _galleryThumbnails[index],
                  fit: BoxFit.cover,
                  errorWidget: Container(
                    color: _softCream,
                    child: const Icon(Icons.image, size: 20, color: Colors.grey),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// 4. Product Title & Rating
  Widget _buildTitleAndRating() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            _productTitle,
            style: GoogleFonts.poppins(
              fontSize: 18.5,
              fontWeight: FontWeight.w700,
              color: _darkCharcoal,
              height: 1.28,
            ),
          ),
          const SizedBox(height: 8),

          // Rating Row
          Row(
            children: [
              // 5 Golden Stars
              Row(
                children: List.generate(
                  5,
                  (index) => const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFFFB300),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_productRating.toStringAsFixed(1)} (${_productReviews > 0 ? '$_productReviews ' : ''}${LocaleService().isHindi ? 'समीक्षाएं' : 'reviews'})',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF616161),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 6. Pricing, Discount & WhatsApp Button
  Widget _buildPriceSection() {
    final price = _productPrice;
    final origPrice = _productOriginalPrice;
    final discount = origPrice != null && origPrice > price
        ? (((origPrice - price) / origPrice) * 100).round()
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Price column
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    '₹ $price',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: _darkCharcoal,
                    ),
                  ),
                  if (origPrice != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '₹ $origPrice',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        color: Colors.grey.shade500,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                  if (discount != null && discount > 0) ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFC8E6C9)),
                      ),
                      child: Text(
                        LocaleService().isHindi ? '$discount% छूट' : '$discount% OFF',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                LocaleService().isHindi
                    ? 'अधिकतम खुदरा मूल्य (सभी कर सहित)'
                    : 'M.R.P. (incl. of all taxes)',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),

          // Support Email Button
          GestureDetector(
            onTap: _openSupportEmailHelp,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFD54F)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.mail_outline_rounded,
                    color: Color(0xFF7B1113),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'booking@mandirm.in',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF7B1113),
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

  /// 8. 4 Service Guarantees
  Widget _buildGuaranteesRow() {
    final isHi = LocaleService().isHindi;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildGuaranteeItem(
              Icons.local_shipping_outlined, isHi ? 'निःशुल्क\nडिलीवरी' : 'Free\nDelivery'),
          _buildGuaranteeItem(
              Icons.verified_user_outlined, isHi ? 'कैश ऑन\nडिलीवरी' : 'Cash on\nDelivery'),
          _buildGuaranteeItem(
              Icons.inventory_2_outlined, isHi ? 'आसान\nवापसी' : 'Easy\nReturns'),
          _buildGuaranteeItem(
              Icons.verified_outlined, isHi ? '100% शुद्ध\nएवं प्रामाणिक' : 'Original\n& Authentic'),
        ],
      ),
    );
  }

  Widget _buildGuaranteeItem(IconData icon, String text) {
    return Column(
      children: [
        Icon(icon, size: 24, color: _darkCharcoal),
        const SizedBox(height: 5),
        Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: _darkCharcoal,
            height: 1.2,
          ),
        ),
      ],
    );
  }

  /// 10. Real Product Details from Admin Dashboard (no hardcoded specs)
  Widget _buildProductDetailsAccordion() {
    final isHi = LocaleService().isHindi;
    final p = widget.initialProduct ?? {};
    final loc = _localizedProduct;

    final description = (isHi
            ? (p['description_hi']?.toString() ?? loc['description']?.toString())
            : p['description']?.toString())
        ?.trim() ?? '';
    final benefits = (isHi
            ? (p['benefits_hi']?.toString() ?? p['benefits']?.toString())
            : p['benefits']?.toString())
        ?.trim() ?? '';
    final howToUse = (isHi
            ? (p['how_to_use_hi']?.toString() ?? p['how_to_use']?.toString())
            : p['how_to_use']?.toString())
        ?.trim() ?? '';
    final material = (isHi
            ? (p['material_hi']?.toString() ?? p['material']?.toString())
            : p['material']?.toString())
        ?.trim() ?? '';
    final dimensions = (p['dimensions']?.toString() ?? '').trim();
    final packageContents = (isHi
            ? (p['package_contents_hi']?.toString() ?? p['package_contents']?.toString())
            : p['package_contents']?.toString())
        ?.trim() ?? '';

    final specs = <MapEntry<String, String>>[
      if (material.isNotEmpty)
        MapEntry(isHi ? 'निर्मित पदार्थ / धातु' : 'Material', material),
      if (dimensions.isNotEmpty)
        MapEntry(isHi ? 'विशिष्ट विवरण व माप' : 'Specifications', dimensions),
      if (packageContents.isNotEmpty)
        MapEntry(isHi ? 'बॉक्स में समाविष्ट' : 'In the Box', packageContents),
    ];

    final rawFaqs = p['faqs'] is List ? (p['faqs'] as List) : const [];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (description.isNotEmpty) ...[
            Text(
              isHi ? 'उत्पाद विवरण' : 'Product Description',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _darkCharcoal,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                height: 1.5,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (benefits.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _badgeCream,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _badgeBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isHi ? 'आध्यात्मिक महत्व एवं लाभ' : 'Spiritual Significance & Benefits',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _primaryMaroon,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    benefits,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      height: 1.45,
                      color: Colors.brown.shade800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (howToUse.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5DDD0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isHi ? 'स्थापना एवं उपयोग विधि' : 'How to Use / Sthapana Vidhi',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    howToUse,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      height: 1.45,
                      color: Colors.grey.shade800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (specs.isNotEmpty) ...[
            Text(
              isHi ? 'उत्पाद विनिर्देश' : 'Product Specifications',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _darkCharcoal,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5DDD0)),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < specs.length; i++) ...[
                    _buildSpecRow(specs[i].key, specs[i].value),
                    if (i < specs.length - 1) const Divider(height: 16),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (rawFaqs.isNotEmpty) ...[
            Text(
              isHi ? 'अक्सर पूछे जाने वाले प्रश्न' : 'Frequently Asked Questions',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _darkCharcoal,
              ),
            ),
            const SizedBox(height: 8),
            ...rawFaqs.map((faqRaw) {
              final faq = faqRaw is Map ? faqRaw : <String, dynamic>{};
              final q = (isHi ? (faq['question_hi'] ?? faq['question']) : faq['question'])?.toString() ?? '';
              final a = (isHi ? (faq['answer_hi'] ?? faq['answer']) : faq['answer'])?.toString() ?? '';
              if (q.isEmpty) return const SizedBox.shrink();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE5DDD0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      q,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _darkCharcoal,
                      ),
                    ),
                    if (a.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        a,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade700),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _darkCharcoal,
            ),
          ),
        ),
      ],
    );
  }

  /// 11. Sticky Bottom Purchase Bar [- 1 +] [Add to Cart] [Buy Now]
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 8,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Quantity Selector [- 1 +]
            Container(
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE5DDD0)),
              ),
              child: Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.remove, size: 18, color: _darkCharcoal),
                    onPressed: () {
                      if (_quantity > 1) setState(() => _quantity--);
                    },
                  ),
                  Text(
                    '$_quantity',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _darkCharcoal,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.add, size: 18, color: _darkCharcoal),
                    onPressed: () {
                      setState(() => _quantity++);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Add to Cart Button (Red filled)
            Expanded(
              flex: 5,
              child: SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8E161B),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _addToCart,
                  icon: const Icon(Icons.shopping_cart_outlined, size: 16),
                  label: Text(
                    LocaleService().isHindi ? 'कार्ट में जोड़ें' : 'Add to Cart',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 8),

            // Buy Now Button (Yellow filled)
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentGold,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _proceedToCheckout,
                  child: Text(
                    LocaleService().isHindi ? 'अभी खरीदें' : 'Buy Now',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
