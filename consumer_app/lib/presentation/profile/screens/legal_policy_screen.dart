import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/l10n/locale_service.dart';
import '../../common/widgets/mandirm_header.dart';

enum PolicyType { terms, privacy, refund, childSafety, help }

/// Bilingual (Hindi & English) Legal, Policies & Help Screen for Mandirm Consumer App.
class LegalPolicyScreen extends StatelessWidget {
  final PolicyType policyType;

  const LegalPolicyScreen({
    super.key,
    required this.policyType,
  });

  static const Color _primaryMaroon = Color(0xFF7A0C16);
  static const Color _warmCreamBg = Color(0xFFFFFDF8);
  static const Color _cardBorder = Color(0xFFEDE4D4);
  static const Color _darkCharcoal = Color(0xFF2C2420);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService().locale,
      builder: (context, currentLocale, _) {
        final isHi = currentLocale == LocaleService.hi;
        final content = _getContent(isHi);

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
              content['title'] as String,
              style: const TextStyle(
                fontFamily: 'Headway',
                fontSize: 16.5,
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
          body: ListView(
            padding: const EdgeInsets.all(16),
            physics: const BouncingScrollPhysics(),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8ED),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFFE0B2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      content['title'] as String,
                      style: const TextStyle(
                        fontFamily: 'Headway',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _primaryMaroon,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      content['subtitle'] as String,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.brown.shade700,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...(content['sections'] as List<Map<String, String>>).map(
                (sec) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sec['heading']!,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _darkCharcoal,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sec['body']!,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _cardBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.mail_outline_rounded, color: _primaryMaroon, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isHi
                            ? 'सहायता संपर्क: helpline@mandirm.in • mandirm.in@gmail.com'
                            : 'Support Contact: helpline@mandirm.in • mandirm.in@gmail.com',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _primaryMaroon,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Map<String, dynamic> _getContent(bool isHi) {
    switch (policyType) {
      case PolicyType.terms:
        return {
          'title': isHi ? 'नियम एवं शर्तें' : 'Terms & Conditions',
          'subtitle': isHi
              ? 'मंदिरम् (Mandirm) की ऑनलाइन पूजा, चढ़ावा, ज्योतिष परामर्श एवं पूजा स्टोर सेवाओं के उपयोग की शर्तें।'
              : 'Terms governing your use of Mandirm online puja, chadhawa, astrology consultation, and store services.',
          'sections': isHi
              ? [
                  {
                    'heading': '1. सेवाओं का स्वरूप',
                    'body':
                        'मंदिरम् भक्तों को देश के प्रमुख मंदिरों में ऑनलाइन पूजा संकल्प, चढ़ावा सेवा, प्रमाणित वैदिक ज्योतिष परामर्श और अभिमंत्रित पूजा सामग्री प्रदान करता है।',
                  },
                  {
                    'heading': '2. संकल्प एवं बुकिंग',
                    'body':
                        'भक्त द्वारा दिया गया नाम, गोत्र और मनोकामना विवरण संबंधित मंदिर के पुरोहित जी द्वारा पूजा संकल्प में उच्चारित किया जाता है। बुकिंग के समय सही विवरण भरना आवश्यक है।',
                  },
                  {
                    'heading': '3. ज्योतिष परामर्श एवं वॉलेट',
                    'body':
                        'लाइव चैट, ऑडियो और वीडियो परामर्श प्रति मिनट शुल्क के आधार पर पवित्र वॉलेट से संचालित होते हैं। वॉलेट बैलेंस समाप्त होने पर सत्र स्वतः रुक जाता है।',
                  },
                  {
                    'heading': '4. मर्यादित आचरण',
                    'body':
                        'परामर्श चैट में व्यक्तिगत फोन नंबर, बाहरी UPI या ईमेल साझा करना सुरक्षा नीति के अंतर्गत प्रतिबंधित है।',
                  },
                ]
              : [
                  {
                    'heading': '1. Scope of Services',
                    'body':
                        'Mandirm connects devotees with sacred temples for online puja sankalp, chadhawa offerings, verified Vedic astrology consultations, and consecrated store items.',
                  },
                  {
                    'heading': '2. Sankalp & Bookings',
                    'body':
                        'Devotee name, gotra, and sankalp wishes submitted at booking are chanted by temple priests during the ritual. Please ensure accurate details before checkout.',
                  },
                  {
                    'heading': '3. Astrology Consultations & Wallet',
                    'body':
                        'Live chat, voice, and video consultations are billed per minute from your Sacred Wallet. Sessions pause automatically if your wallet balance is exhausted.',
                  },
                  {
                    'heading': '4. Community Safety',
                    'body':
                        'Sharing personal phone numbers, external UPI IDs, or email addresses inside consultation chats is prohibited under Mandirm safety guidelines.',
                  },
                ],
        };
      case PolicyType.privacy:
        return {
          'title': isHi ? 'गोपनीयता नीति' : 'Privacy Policy',
          'subtitle': isHi
              ? 'आपकी व्यक्तिगत जानकारी, जन्म विवरण और भुगतान डेटा की सुरक्षा के प्रति हमारी प्रतिबद्धता।'
              : 'How Mandirm collects, uses, and safeguards your personal, birth, and payment information.',
          'sections': isHi
              ? [
                  {
                    'heading': '1. एकत्रित जानकारी',
                    'body':
                        'हम केवल आपका नाम, ईमेल/फ़ोन, गोत्र, राशि, जन्म विवरण (कुंडली हेतु) और प्रसाद डिलीवरी पता एकत्र करते हैं ताकि सेवाएं सुचारू रूप से दी जा सकें।',
                  },
                  {
                    'heading': '2. भुगतान सुरक्षा',
                    'body':
                        'सभी भुगतान Razorpay के एन्क्रिप्टेड गेटवे के माध्यम से संसाधित होते हैं। मंदिरम् आपके कार्ड या बैंक पासवर्ड को कभी संग्रहीत नहीं करता।',
                  },
                  {
                    'heading': '3. डेटा गोपनीयता',
                    'body':
                        'आपकी कुंडली और ज्योतिष परामर्श पूर्णतः गोपनीय रखे जाते हैं और किसी तृतीय पक्ष को बेचे नहीं जाते।',
                  },
                ]
              : [
                  {
                    'heading': '1. Information We Collect',
                    'body':
                        'We collect only the details needed to deliver your rituals and orders, including name, email/phone, gotra, birth details for Kundli analysis, and prasad delivery address.',
                  },
                  {
                    'heading': '2. Payment Security',
                    'body':
                        'All transactions are processed through Razorpay encrypted payment infrastructure. Mandirm never stores your card or banking credentials.',
                  },
                  {
                    'heading': '3. Confidentiality',
                    'body':
                        'Your Kundli charts and astrology consultations remain strictly private and are never sold to third parties.',
                  },
                ],
        };
      case PolicyType.refund:
        return {
          'title': isHi ? 'रिफंड एवं रद्दीकरण नीति' : 'Refund & Cancellation Policy',
          'subtitle': isHi
              ? 'ऑनलाइन पूजा, चढ़ावा, स्टोर ऑर्डर और वॉलेट रिफंड से संबंधित नियम।'
              : 'Guidelines for refunds and cancellations across pujas, chadhawa, store orders, and wallet recharges.',
          'sections': isHi
              ? [
                  {
                    'heading': '1. पूजा एवं चढ़ावा बुकिंग',
                    'body':
                        'अनुष्ठान प्रारंभ होने से 24 घंटे पहले तक रद्द करने पर पूर्ण रिफंड आपके पवित्र वॉलेट या मूल भुगतान माध्यम में 5-7 कार्यदिवसों में वापस किया जाता है।',
                  },
                  {
                    'heading': '2. पूजा स्टोर ऑर्डर',
                    'body':
                        'क्षतिग्रस्त या गलत उत्पाद प्राप्त होने पर डिलीवरी के 7 दिनों के भीतर अनबॉक्सिंग फोटो सहित store@mandirm.in पर संपर्क करें।',
                  },
                  {
                    'heading': '3. वॉलेट रिचार्ज',
                    'body':
                        'तकनीकी त्रुटि से कटी राशि यदि वॉलेट में नहीं जुड़ती है, तो 3-5 कार्यदिवसों में स्वतः बैंक खाते में वापस कर दी जाती है।',
                  },
                ]
              : [
                  {
                    'heading': '1. Puja & Chadhawa Bookings',
                    'body':
                        'Cancellations requested at least 24 hours prior to the scheduled ritual are eligible for a full refund to your Sacred Wallet or original payment method within 5–7 business days.',
                  },
                  {
                    'heading': '2. Puja Store Orders',
                    'body':
                        'If you receive a damaged or incorrect item, contact store@mandirm.in within 7 days of delivery with photos for a replacement or refund.',
                  },
                  {
                    'heading': '3. Wallet Recharges',
                    'body':
                        'If a payment is debited due to a network error without crediting your Sacred Wallet, it is automatically reversed within 3–5 business days.',
                  },
                ],
        };
      case PolicyType.childSafety:
        return {
          'title': isHi ? 'बाल सुरक्षा मानक' : 'Child Safety Standards',
          'subtitle': isHi
              ? 'मंदिरम् ऐप पर बाल सुरक्षा एवं CSAE के विरुद्ध शून्य-सहिष्णुता नीति।'
              : 'Mandirm zero-tolerance policy against child sexual abuse and exploitation (CSAE).',
          'sections': isHi
              ? [
                  {
                    'heading': '1. शून्य-सहिष्णुता नीति',
                    'body':
                        'मंदिरम् किसी भी प्रकार के बाल शोषण (CSAE/CSAM) का कड़ा विरोध करता है। उल्लंघन करने वाले किसी भी खाते को तुरंत स्थायी रूप से बंद कर कानूनी कार्रवाई की जाती है।',
                  },
                  {
                    'heading': '2. शिकायत एवं संपर्क',
                    'body':
                        'बाल सुरक्षा से संबंधित किसी भी रिपोर्ट के लिए कृपया mandirm.in@gmail.com या darshanurs54@gmail.com पर तुरंत सूचित करें।',
                  },
                ]
              : [
                  {
                    'heading': '1. Zero-Tolerance Policy',
                    'body':
                        'Mandirm strictly prohibits any form of Child Sexual Abuse and Exploitation (CSAE/CSAM). Any violating account is immediately terminated and reported to relevant authorities.',
                  },
                  {
                    'heading': '2. Child Safety Point of Contact',
                    'body':
                        'To report any child safety concern, contact our designated safety team immediately at mandirm.in@gmail.com or darshanurs54@gmail.com.',
                  },
                ],
        };
      case PolicyType.help:
        return {
          'title': isHi ? 'सहायता एवं संपर्क' : 'Help & Support',
          'subtitle': isHi
              ? 'पूजा बुकिंग, प्रसाद ट्रैकिंग, वॉलेट या ज्योतिष परामर्श में सहायता के लिए हम सदैव तत्पर हैं।'
              : 'We are here 24/7 to assist you with puja bookings, prasad tracking, wallet, and consultations.',
          'sections': isHi
              ? [
                  {
                    'heading': '1. पूजा एवं चढ़ावा सहायता',
                    'body': 'ईमेल: booking@mandirm.in • संकल्प एवं लाइव दर्शन समय की जानकारी हेतु।',
                  },
                  {
                    'heading': '2. पूजा स्टोर एवं डिलीवरी सहायता',
                    'body': 'ईमेल: store@mandirm.in • प्रसाद व उत्पाद ऑर्डर ट्रैकिंग हेतु।',
                  },
                  {
                    'heading': '3. सामान्य एवं वॉलेट सहायता',
                    'body': 'ईमेल: helpline@mandirm.in • हेल्पलाइन: +91 8000 108 108 (प्रातः 7 से रात्रि 10 बजे तक)।',
                  },
                ]
              : [
                  {
                    'heading': '1. Puja & Chadhawa Support',
                    'body': 'Email: booking@mandirm.in • For sankalp status and live darshan schedules.',
                  },
                  {
                    'heading': '2. Puja Store & Delivery Support',
                    'body': 'Email: store@mandirm.in • For prasad and sacred product shipment tracking.',
                  },
                  {
                    'heading': '3. General & Wallet Helpline',
                    'body': 'Email: helpline@mandirm.in • Helpline: +91 8000 108 108 (7:00 AM – 10:00 PM IST).',
                  },
                ],
        };
    }
  }
}
