import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../../features/profile/domain/profile_notifier.dart';

class InvestorContractModal extends ConsumerStatefulWidget {
  const InvestorContractModal({super.key});

  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const InvestorContractModal(),
    );
  }

  @override
  ConsumerState<InvestorContractModal> createState() =>
      _InvestorContractModalState();
}

class _InvestorContractModalState extends ConsumerState<InvestorContractModal> {
  bool _isAgreed = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Color(0xFFFAFAFB),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFF8A929E),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Investor Risk Acknowledgment & Terms of Service',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1A1A1A),
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildIntro(context),
                  const SizedBox(height: 32),
                  _buildSection(
                    '1. High Risk of Total Loss',
                    'Investing in startups is inherently speculative. The vast majority of early-stage companies fail. If a startup you invest in fails, neither the startup nor the Platform will refund your investment.\n\nDo not invest money you cannot afford to lose. You should only invest capital that will not alter your standard of living if completely lost.\n\nThe Platform does not guarantee any returns, dividends, or profits.',
                  ),
                  _buildSection(
                    '2. Risk of Misrepresentation, Mismanagement, and Fraud',
                    'While the Platform conducts basic Know Your Customer (KYC) and Anti-Money Laundering (AML) checks on companies listed on our app, we cannot predict human behavior or guarantee the moral integrity of founders.\n\nNo Guarantee of Founder Conduct: Investors acknowledge that human actions are unpredictable. The Platform cannot guarantee that founders will execute their business plans, communicate truthfully, or act in the best interest of investors.\n\nPlatform Immunity: You agree that the Platform is an intermediary and is not liable for instances where founders mismanage funds, misrepresent their business, or commit fraud. Investors bear the sole responsibility for choosing which startups to trust.',
                  ),
                  _buildSection(
                    '3. Lack of Liquidity (Your Money is Locked Up)',
                    'Unlike investing in public stocks, shares in a private startup are highly illiquid.\n\n• You cannot easily sell your shares to someone else.\n• There is no recognized secondary market for these investments.\n\nYou must be prepared to hold your investment indefinitely, often for 5 to 10 years, until a major liquidity event occurs (such as an acquisition or an IPO), which may never happen.',
                  ),
                  _buildSection(
                    '4. Dilution Risk',
                    'If the startup you invest in succeeds, it will likely need to raise more capital in the future. When they issue new shares to new investors, your percentage of ownership in the company will decrease (be diluted).',
                  ),
                  _buildSection(
                    '5. Investor Responsibility and Due Diligence',
                    'The Platform does not provide financial, legal, or tax advice, nor do we endorse or recommend any specific startup.\n\nChoose Wisely: You are solely responsible for reviewing the startup\'s pitch, financials, and team before investing.\n\nSeek Outside Counsel: We strongly recommend consulting with a personal financial advisor, attorney, or tax professional before making any investment decisions.',
                  ),
                  _buildSection(
                    '6. Privacy and Data Handling',
                    'To comply with financial regulations, the Platform must collect sensitive personal information, including government-issued IDs, tax information, and banking details.\n\n• We use industry-standard encryption to protect your data.\n• We will not sell your personal data to third-party marketers.\n• We will only share your information with necessary third parties (such as payment processors, escrow agents, and regulatory bodies) to facilitate your investment securely and comply with the law.',
                  ),
                  const SizedBox(height: 32),

                  // Verification Checkbox
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFFFF).withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: _isAgreed
                              ? const Color(0xFF3B82F6).withValues(alpha: 0.5)
                              : const Color(0x1F000000)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Theme(
                          data:
                              ThemeData(unselectedWidgetColor: const Color(0xFF6B7280)),
                          child: Checkbox(
                            value: _isAgreed,
                            onChanged: (v) =>
                                setState(() => _isAgreed = v ?? false),
                            activeColor: const Color(0xFF3B82F6),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'I acknowledge that I have read and understand the Risks and Policies above. I understand that investing in startups involves a high risk of total financial loss and that the Platform is not liable for founder conduct.',
                            style: TextStyle(
                              color: Color(0xFF525A66),
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                  Center(
                    child: Text(
                      '© 2024 Funderaa Platform. All Rights Reserved.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: const Color(0xFF6B7280),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isAgreed
                    ? () async {
                        // Persist to profile
                        await ref
                            .read(profileNotifierProvider.notifier)
                            .agreeToTerms();
                        if (!context.mounted) return;
                        Navigator.pop(context, true);
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: const Color(0xFF1A1A1A),
                  disabledBackgroundColor: const Color(0x14000000),
                  disabledForegroundColor: const Color(0xFF8A929E),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Text(
                  _isAgreed ? 'Accept & Agree' : 'Please read to the end',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntro(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF).withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x1F000000)),
      ),
      child: Text(
        'Welcome to Funderaa (the "Platform"). By creating an investor profile and participating in any funding rounds on this Platform, you agree to the following terms, conditions, and risk disclosures.\n\nRead this carefully. Investing in early-stage startups involves a high degree of risk, including the complete loss of your investment.',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          color: const Color(0xFF525A66),
          height: 1.5,
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1E3A8A),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          content,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: const Color(0xFF525A66),
            height: 1.6,
          ),
        ),
      ],
    );
  }
}
