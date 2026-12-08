import 'package:flutter/material.dart';
import 'package:junubullion/screens/main_screen.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';
import 'package:junubullion/widgets/home/custom_appbar.dart';
import 'package:junubullion/widgets/home/custom_bottomnavigationbar.dart';
import 'package:junubullion/widgets/home/custom_drawer.dart';

const Color _lightGold = Color(0xffFFE08A);
const Color _gold = Color(0xffC99C0A);

class CareersScreen extends StatefulWidget {
  const CareersScreen({super.key});

  @override
  State<CareersScreen> createState() => _CareersScreenState();
}

class _CareersScreenState extends State<CareersScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xffFAFAF8),
      drawer: const CustomDrawer(),
      appBar: CustomAppBar(scaffoldKey: _scaffoldKey),
      body: const SingleChildScrollView(child: CareersContent()),
      bottomNavigationBar: CustomBottomNavigationBar(
        currentIndex: 0,
        onTap: _switchToTab,
      ),
    );
  }

  void _switchToTab(int index) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => MainScreen(initialIndex: index)),
      (route) => false,
    );
  }
}

class CareersContent extends StatefulWidget {
  const CareersContent({super.key});

  @override
  State<CareersContent> createState() => _CareersContentState();
}

class _CareersContentState extends State<CareersContent> {
  final GlobalKey _openingsKey = GlobalKey();
  final GlobalKey _talkToUsKey = GlobalKey();

  void _scrollTo(GlobalKey key) {
    final targetContext = key.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CareersHeroBanner(onExplore: () => _scrollTo(_openingsKey)),
        CurrentOpeningsSection(
          key: _openingsKey,
          onApply: () => _scrollTo(_talkToUsKey),
        ),
        TalkToUsSection(key: _talkToUsKey),
      ],
    );
  }
}

class CareersHeroBanner extends StatelessWidget {
  const CareersHeroBanner({super.key, required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Background photo
        Positioned.fill(
          child: Image.asset(
            'assets/careerBg.png',
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            errorBuilder: (_, __, ___) =>
                const ColoredBox(color: AppColors.primaryRed),
          ),
        ),

        // Maroon tint over the photo
        Positioned.fill(
          child: ColoredBox(color: AppColors.primaryRed.withOpacity(0.60)),
        ),

        // Content (decides the banner height)
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 30, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TranslatedText(
                'CAREERS AT JUNU BULLION',
                style: TextStyle(
                  // fontFamily: _font,
                  color: AppColors.limeYellow,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              const TranslatedText(
                'Build Your Future With Junu Bullion',
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 27,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              const TranslatedText(
                'Join a company focused on gold and silver bullion, physical '
                'precious metals and customer relationships. Discover the '
                'industry behind gold bars, gold coins and silver bullion in '
                'Singapore.',
                style: TextStyle(color: AppColors.white, fontSize: 14),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: onExplore,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.mustard,
                  foregroundColor: AppColors.primaryRed,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: const TranslatedText(
                  'Explore Career Opportunities',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class JobOpening {
  const JobOpening({
    required this.title,
    required this.location,
    required this.description,
    required this.type,
    required this.mode,
    required this.experience,
  });

  final String title;
  final String location;
  final String description;
  final String type;
  final String mode;
  final String experience;
}

class CurrentOpeningsSection extends StatelessWidget {
  const CurrentOpeningsSection({super.key, required this.onApply});

  final VoidCallback onApply;

  static const List<JobOpening> _openings = [
    JobOpening(
      title: 'App Developer',
      location: 'Kerala, India',
      description:
          'We are looking for a motivated App Developer to design and '
          'develop our mobile applications, ensuring a seamless user '
          'experience across platforms.',
      type: 'Full Time',
      mode: 'On-site',
      experience: '1-2 years',
    ),
    JobOpening(
      title: 'Sales Executive',
      location: 'Kerala, India',
      description:
          'We are looking for a motivated Sales Executive to build customer '
          'relationships, explain our bullion products and help grow sales.',
      type: 'Full Time',
      mode: 'On-site',
      experience: '1-2 years',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff682428), Color(0xff2D2D33)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TranslatedText(
            'CURRENT OPENINGS',
            style: TextStyle(
              // fontFamily: _font,
              color: AppColors.limeYellow,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          const TranslatedText(
            'We hire for passion, integrity and character. Bring your skills, '
            'curiosity and ambition. We\'ll bring the opportunities, '
            'mentorship and a team that supports your growth.',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
          const SizedBox(height: 18),
          for (final job in _openings) ...[
            JobCard(job: job, onApply: onApply),
            if (job != _openings.last) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.job, required this.onApply});

  final JobOpening job;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 24, 14, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.pink, AppColors.yellowBg],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TranslatedText(
                      job.title,
                      style: const TextStyle(
                        color: AppColors.primaryRed,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    TranslatedText(
                      job.location,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _ApplyButton(onTap: onApply),
            ],
          ),
          const SizedBox(height: 8),
          TranslatedText(
            job.description,
            style: const TextStyle(color: AppColors.black, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _InfoChip(job.type)),
              const SizedBox(width: 24),
              Expanded(child: _InfoChip(job.mode)),
              const SizedBox(width: 24),
              Expanded(child: _InfoChip(job.experience)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApplyButton extends StatelessWidget {
  const _ApplyButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        width: 116,
        height: 34,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [
              Color.fromRGBO(136, 28, 27, 1),
              Color.fromRGBO(34, 7, 7, 1),
            ],
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: const Center(
            child: TranslatedText(
              'Apply',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xffF7C7BD),
        borderRadius: BorderRadius.circular(5),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: TranslatedText(
          label,
          style: const TextStyle(
            // fontFamily: _font,
            color: AppColors.primaryRed,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class TalkToUsSection extends StatelessWidget {
  const TalkToUsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 28),
      decoration: BoxDecoration(
        color: AppColors.limeYellow,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TranslatedText(
            'TALK TO US',
            style: TextStyle(
              // fontFamily: _font,
              color: AppColors.primaryRed,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12),
          TranslatedText(
            'Questions about an open role, your application, or what it\'s '
            'like to build with us? Our team is here to help!',
            style: TextStyle(
              // fontFamily: _font,
              color: Colors.black,
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 24),
          _ContactTile(
            icon: Icons.email,
            title: 'EMAIL HR',
            value: 'works@junubullion.com',
            note: 'For applications & career enquiries',
          ),
          SizedBox(height: 26),
          _ContactTile(
            icon: Icons.call,
            title: 'CALL US',
            value: '+91 8826111355',
            note: 'Mon-Fri, 9:00 am – 06:00 pm IST',
          ),
          SizedBox(height: 40),
          _ContactTile(
            icon: Icons.location_on,
            title: 'LOCATION',
            value: 'Carnival Infopark, Phase 1',
            note: 'Kakkanad, Ernakulam, Kerala, India',
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.note,
  });

  final IconData icon;
  final String title;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 10),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xffFBC0C0),
            // border: Border.all(color: const Color(0xffFFCC4D)),
          ),
          child: Icon(icon, size: 20, color: AppColors.primaryRed),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TranslatedText(
                title,
                style: const TextStyle(
                  // fontFamily: _font,
                  color: AppColors.primaryRed,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              TranslatedText(
                value,
                style: const TextStyle(
                  // fontFamily: _font,
                  color: Color.fromRGBO(182, 43, 42, 1),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              TranslatedText(
                note,
                style: const TextStyle(
                  // fontFamily: _font,
                  color: Colors.black,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
