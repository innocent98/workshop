import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/support_contact.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../data/mock_support_data.dart';
import '../../domain/models/faq.dart';
import '../widgets/support_category_card.dart';
import '../widgets/faq_item.dart';

/// Opens a link outside the app; false when nothing on the device can.
typedef LinkOpener = Future<bool> Function(Uri uri);

Future<bool> _openExternally(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

class SupportPage extends StatefulWidget {
  final LinkOpener openLink;

  const SupportPage({super.key, this.openLink = _openExternally});

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  FAQCategory _selectedFAQCategory = FAQCategory.bookings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 16.h),

                // Header
                _buildHeader(),

                SizedBox(height: 20.h),

                // Support Categories Grid
                _buildCategoriesGrid(),

                SizedBox(height: 24.h),

                // Quick Help Cards (temporarily hidden)
                // _buildQuickHelpSection(),
                SizedBox(height: 28.h),

                // My Support Requests
                // _buildSupportRequestsSection(),

                // SizedBox(height: 28.h),

                // FAQs
                _buildFAQsSection(),

                SizedBox(height: 24.h),

                _buildContactSection(),

                SizedBox(height: 24.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeaderText('Workchop Support', size: HeaderSize.h4),
        SizedBox(height: 1.h),
        BodyText(
          'Get help with bookings, artisans, or payments',
          size: BodySize.small,
          color: AppColors.textSecondary,
        ),
      ],
    );
  }

  Widget _buildCategoriesGrid() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
      decoration: BoxDecoration(
        color: Color(0xFFEBEBEB),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 20.w,
          mainAxisSpacing: 20.h,
          childAspectRatio: 0.9,
        ),
        itemCount: MockSupportData.supportCategories.length,
        itemBuilder: (context, index) {
          final category = MockSupportData.supportCategories[index];
          return SupportCategoryCard(
            category: category,
            onTap: () {
              _openWhatsAppSupport(
                message:
                    'Hi Workchop Support, I need help with ${category.title.replaceAll('\n', ' ')}.',
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFAQsSection() {
    final faqs = MockSupportData.getFAQsByCategory(_selectedFAQCategory);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeaderText('FAQs', size: HeaderSize.h4),

        SizedBox(height: 12.h),

        // FAQ tabs and list
        Container(
          decoration: BoxDecoration(
            color: Color(0xFFEBEBEB),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Column(
            children: [
              // Category tabs
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFAQTab(
                      'Bookings',
                      FAQCategory.bookings,
                      _selectedFAQCategory == FAQCategory.bookings,
                    ),
                    _buildFAQTab(
                      'Payments',
                      FAQCategory.payments,
                      _selectedFAQCategory == FAQCategory.payments,
                    ),
                    _buildFAQTab(
                      'App Guide',
                      FAQCategory.appGuide,
                      _selectedFAQCategory == FAQCategory.appGuide,
                    ),
                    _buildFAQTab(
                      'Safety',
                      FAQCategory.safety,
                      _selectedFAQCategory == FAQCategory.safety,
                    ),
                  ],
                ),
              ),

              // FAQs list
              if (faqs.isEmpty)
                Padding(
                  padding: EdgeInsets.all(24.r),
                  child: BodyText(
                    'No FAQs available',
                    size: BodySize.medium,
                    color: AppColors.textSecondary,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ...faqs.map(
                  (faq) => Padding(
                    // Keyed so an open answer does not carry over to another tab.
                    key: ValueKey(faq.id),
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: FAQItem(faq: faq),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContactSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeaderText('Talk to Support', size: HeaderSize.h4),
        SizedBox(height: 4.h),
        BodyText(
          'Still stuck? Chat with us on WhatsApp or email '
          '${SupportContact.email}.',
          size: BodySize.small,
          color: AppColors.textSecondary,
        ),
        SizedBox(height: 12.h),
        PrimaryButton(
          label: 'Chat on WhatsApp',
          icon: Icons.chat_bubble_outline,
          onPressed: () => _openWhatsAppSupport(
            message: 'Hi Workchop Support, I need help.',
          ),
        ),
        SizedBox(height: 10.h),
        OutlinedButton.icon(
          onPressed: _openEmailSupport,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize: const Size.fromHeight(48),
          ),
          icon: const Icon(Icons.mail_outline),
          label: const Text('Email us'),
        ),
      ],
    );
  }

  Widget _buildFAQTab(String label, FAQCategory category, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFAQCategory = category;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: BodyText(
          label,
          size: BodySize.small,
          color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }

  Future<bool> _open(Uri uri) async {
    try {
      return await widget.openLink(uri);
    } catch (e) {
      debugPrint('Could not open a ${uri.scheme} link: $e');
      return false;
    }
  }

  Future<void> _openWhatsAppSupport({required String message}) async {
    final encoded = Uri.encodeComponent(message);
    final whatsappUri = Uri.parse(
      'https://wa.me/${SupportContact.whatsappNumber}?text=$encoded',
    );
    if (await _open(whatsappUri)) return;
    if (await _open(Uri(scheme: 'tel', path: SupportContact.phone))) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "We couldn't open WhatsApp. Call us on "
          '${SupportContact.phoneDisplay}',
        ),
      ),
    );
  }

  Future<void> _openEmailSupport() async {
    final emailUri = Uri(
      scheme: 'mailto',
      path: SupportContact.email,
      query: 'subject=${Uri.encodeComponent('Workchop support')}',
    );
    if (await _open(emailUri) || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          "We couldn't open an email app. Write to ${SupportContact.email}",
        ),
        action: SnackBarAction(
          label: 'Copy',
          onPressed: () => Clipboard.setData(
            const ClipboardData(text: SupportContact.email),
          ),
        ),
      ),
    );
  }
}
