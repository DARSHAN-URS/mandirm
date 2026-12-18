import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/locale_service.dart';
import '../../common/widgets/mandirm_header.dart';

enum AstroPolicyType { terms, privacy, refund, childSafety, help }

/// Bilingual (Hindi & English) Legal, Policies & Support Screen for Mandirm Astrologer App.
class AstrologerLegalPolicyScreen extends StatelessWidget {
  final AstroPolicyType policyType;

  const AstrologerLegalPolicyScreen({
    super.key,
    required this.policyType,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService().locale,
      builder: (context, currentLocale, _) {
        final isHi = currentLocale == LocaleService.hi;
        final content = _getContent(isHi);

        return Scaffold(
          backgroundColor: const Color(0xFFFFFDF8),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 1,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primaryMaroon, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              content['title'] as String,
              style: const TextStyle(
                fontFamily: 'Headway',
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryMaroon,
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
                  color: AppColors.warmCream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.marigoldGold.withValues(alpha: 0.45)),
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
                        color: AppColors.primaryMaroon,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      content['subtitle'] as String,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textSecondary,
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
                    border: Border.all(color: AppColors.lightBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sec['heading']!,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sec['body']!,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.textSecondary,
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
                  border: Border.all(color: AppColors.lightBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.support_agent_rounded, color: AppColors.primaryMaroon, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isHi
                            ? 'आचार्य सहायता डेस्क: astro@mandirm.in • helpline@mandirm.in'
                            : 'Acharya Support Desk: astro@mandirm.in • helpline@mandirm.in',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryMaroon,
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
      case AstroPolicyType.terms:
        return {
          'title': isHi ? 'आचार्य नियम एवं शर्तें' : 'Acharya Terms & Conditions',
          'subtitle': isHi
              ? 'मंदिरम् आचार्य पोर्टल पर ज्योतिष परामर्श, अनुष्ठान एवं दक्षिणा भुगतान से संबंधित नियम।'
              : 'Terms governing consultations, rituals, and payouts on the Mandirm Acharya Portal.',
          'sections': isHi
              ? [
                  {
                    'heading': '1. प्रामाणिक वैदिक मार्गदर्शन',
                    'body':
                        'सभी आचार्यों से अपेक्षा की जाती है कि वे भक्तों को शास्त्रोक्त, सम्मानजनक एवं सकारात्मक ज्योतिषीय मार्गदर्शन प्रदान करें।',
                  },
                  {
                    'heading': '2. दक्षिणा एवं भुगतान (T+1)',
                    'body':
                        'प्रत्येक सफल परामर्श की दक्षिणा राशि आपके आचार्य वॉलेट में जुड़ती है और T+1 कार्यदिवस में सत्यापित बैंक खाते में स्थानांतरित की जाती है।',
                  },
                  {
                    'heading': '3. गोपनीयता एवं सुरक्षा नियम',
                    'body':
                        'भक्तों के साथ व्यक्तिगत फोन नंबर, बाहरी UPI या निजी संपर्क साझा करना सख्त वर्जित है।',
                  },
                ]
              : [
                  {
                    'heading': '1. Authentic Vedic Guidance',
                    'body':
                        'All Acharyas agree to provide respectful, scriptural, and constructive astrological guidance to devotees.',
                  },
                  {
                    'heading': '2. Dakshina & T+1 Payouts',
                    'body':
                        'Earnings from completed consultations are credited to your Acharya Wallet and settled to your verified bank account on a T+1 business day cycle.',
                  },
                  {
                    'heading': '3. Platform Safety Rules',
                    'body':
                        'Sharing personal phone numbers, external UPI IDs, or private contact links with devotees is strictly prohibited.',
                  },
                ],
        };
      case AstroPolicyType.privacy:
        return {
          'title': isHi ? 'गोपनीयता नीति' : 'Privacy Policy',
          'subtitle': isHi
              ? 'आचार्य KYC दस्तावेज़, बैंक विवरण और सत्र डेटा की सुरक्षा नीति।'
              : 'How Mandirm protects Acharya KYC documents, bank details, and session records.',
          'sections': isHi
              ? [
                  {
                    'heading': '1. KYC एवं बैंक डेटा सुरक्षा',
                    'body':
                        'आपका पैन, आधार, बैंक खाता और प्रमाण-पत्र केवल सत्यापन व दक्षिणा भुगतान के लिए एन्क्रिप्टेड रूप में सुरक्षित रखे जाते हैं।',
                  },
                  {
                    'heading': '2. भक्त डेटा की गोपनीयता',
                    'body':
                        'परामर्श के दौरान प्राप्त भक्त के जन्म विवरण एवं प्रश्न पूर्णतः गोपनीय हैं और पोर्टल से बाहर साझा नहीं किए जा सकते।',
                  },
                ]
              : [
                  {
                    'heading': '1. KYC & Bank Data Protection',
                    'body':
                        'Your PAN, Aadhaar, bank account, and Vedic certificates are stored encrypted solely for verification and payout settlements.',
                  },
                  {
                    'heading': '2. Devotee Confidentiality',
                    'body':
                        'Devotee birth charts and consultation discussions are strictly confidential and may not be shared outside the platform.',
                  },
                ],
        };
      case AstroPolicyType.refund:
        return {
          'title': isHi ? 'भुगतान एवं विवाद नीति' : 'Payout & Dispute Policy',
          'subtitle': isHi
              ? 'सत्र रद्दीकरण, वॉलेट निकासी एवं तकनीकी समायोजन के नियम।'
              : 'Guidelines for session cancellations, wallet withdrawals, and dispute adjustments.',
          'sections': isHi
              ? [
                  {
                    'heading': '1. बैंक खाता निकासी',
                    'body':
                        'वॉलेट से बैंक खाते में स्थानांतरण अनुरोध सामान्यतः 24 से 48 कार्य घंटों में संसाधित होता है।',
                  },
                  {
                    'heading': '2. तकनीकी व्यवधान',
                    'body':
                        'यदि नेटवर्क त्रुटि के कारण कॉल 60 सेकंड से पहले कट जाती है, तो उस मिनट का शुल्क समायोजित किया जा सकता है।',
                  },
                ]
              : [
                  {
                    'heading': '1. Bank Withdrawals',
                    'body':
                        'Payout withdrawal requests from your Acharya Wallet are processed to your verified bank account within 24–48 business hours.',
                  },
                  {
                    'heading': '2. Technical Disconnections',
                    'body':
                        'If a session drops within 60 seconds due to a network error, partial-minute billing may be adjusted.',
                  },
                ],
        };
      case AstroPolicyType.childSafety:
        return {
          'title': isHi ? 'बाल सुरक्षा मानक' : 'Child Safety Standards',
          'subtitle': isHi
              ? 'मंदिरम् पर बाल सुरक्षा एवं CSAE के विरुद्ध शून्य-सहिष्णुता नीति।'
              : 'Mandirm zero-tolerance policy against child sexual abuse and exploitation (CSAE).',
          'sections': isHi
              ? [
                  {
                    'heading': '1. शून्य-सहिष्णुता नीति',
                    'body':
                        'मंदिरम् किसी भी प्रकार के बाल शोषण (CSAE/CSAM) का पूर्ण विरोध करता है। उल्लंघन पर खाता तत्काल बंद कर कानूनी कार्रवाई की जाती है।',
                  },
                  {
                    'heading': '2. संपर्क',
                    'body': 'रिपोर्ट करने हेतु: mandirm.in@gmail.com या darshanurs54@gmail.com',
                  },
                ]
              : [
                  {
                    'heading': '1. Zero-Tolerance Policy',
                    'body':
                        'Mandirm strictly prohibits CSAE/CSAM. Violating accounts are immediately terminated and reported to authorities.',
                  },
                  {
                    'heading': '2. Safety Contact',
                    'body': 'Report concerns to: mandirm.in@gmail.com or darshanurs54@gmail.com',
                  },
                ],
        };
      case AstroPolicyType.help:
        return {
          'title': isHi ? 'आचार्य सहायता केंद्र' : 'Acharya Help & Support',
          'subtitle': isHi
              ? 'KYC सत्यापन, लाइव कतार और भुगतान सहायता के लिए संपर्क विवरण।'
              : 'Support channels for KYC verification, live queue, and payout assistance.',
          'sections': isHi
              ? [
                  {
                    'heading': '1. आचार्य सत्यापन एवं भुगतान डेस्क',
                    'body': 'ईमेल: astro@mandirm.in • दस्तावेज़, प्रोफ़ाइल और बैंक निकासी सहायता हेतु।',
                  },
                  {
                    'heading': '2. हेल्पलाइन',
                    'body': 'ईमेल: helpline@mandirm.in • फ़ोन: +91 8000 108 108',
                  },
                ]
              : [
                  {
                    'heading': '1. Verification & Payout Desk',
                    'body': 'Email: astro@mandirm.in • For KYC documents, profile approval, and bank payouts.',
                  },
                  {
                    'heading': '2. Helpline',
                    'body': 'Email: helpline@mandirm.in • Phone: +91 8000 108 108',
                  },
                ],
        };
    }
  }
}
