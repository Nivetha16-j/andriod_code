import 'package:flutter/material.dart';
import 'package:junubullion/providers/currency_provider.dart';
import 'package:junubullion/screens/menu/aboutus.dart';
import 'package:junubullion/screens/menu/brands.dart';
import 'package:junubullion/screens/menu/careers.dart';
import 'package:junubullion/screens/menu/contactus.dart';
import 'package:junubullion/screens/menu/faq.dart';
import 'package:junubullion/screens/menu/privacy.dart';
import 'package:junubullion/screens/menu/testimonials.dart';
import 'package:junubullion/screens/plans/gsp/gsp_details.dart';
import 'package:junubullion/screens/plans/jsc/jsc_details.dart';
import 'package:junubullion/services/jsc_services.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';
import 'package:junubullion/screens/menu/wallet.dart';
import 'package:provider/provider.dart';
import 'package:junubullion/providers/language_provider.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'dart:developer';
import 'package:url_launcher/url_launcher.dart';

class CustomDrawer extends StatefulWidget {
  const CustomDrawer({super.key});

  @override
  State<CustomDrawer> createState() => _CustomDrawerState();
}

class _CustomDrawerState extends State<CustomDrawer> {
  static const Color accentGold = Color(0xFFE4B42D);

  bool isJscExpanded = false;
  bool isGspExpanded = false;

  bool hasJscRegistration = false;
  bool hasGspRegistration = false;
  bool isLoadingApplication = true;

  @override
  initState() {
    super.initState();
    _checkJscRegistration();
    _checkGspRegistration();
  }

  Future<void> _checkJscRegistration() async {
    try {
      final result = await JscService.getApplication(applicationType: 'JSC');

      if (!mounted) return;

      setState(() {
        hasJscRegistration = result["hasRegistration"] == true;
        isLoadingApplication = false;
      });
    } catch (e) {
      debugPrint('JSC registration check error: $e');

      if (!mounted) return;

      setState(() {
        hasJscRegistration = false;
        isLoadingApplication = false;
      });
    }
  }

  Future<void> _checkGspRegistration() async {
    try {
      final result = await JscService.getApplication(applicationType: 'GSP');

      if (!mounted) return;

      setState(() {
        hasGspRegistration = result["hasRegistration"] == true;
        isLoadingApplication = false;
      });
    } catch (e) {
      debugPrint('JSC registration check error: $e');

      if (!mounted) return;

      setState(() {
        hasGspRegistration = false;
        isLoadingApplication = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: MediaQuery.of(context).size.width * 0.8,
      child: Container(
        decoration: const BoxDecoration(gradient: AppColors.BgGradient),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  children: [
                    // =========================
                    // ABOUT US
                    // =========================
                    _drawerTile(
                      context,
                      assetIcon: "assets/aboutus.png",
                      title: "About us",
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AboutUsScreen(),
                          ),
                        );
                      },
                    ),

                    // =========================
                    // CONTACT US
                    // =========================
                    _drawerTile(
                      context,
                      assetIcon: "assets/contactus.png",
                      title: "Contact Us",
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => ContactUsScreen()),
                        );
                      },
                    ),

                    // =========================
                    // FAQ
                    // =========================
                    _drawerTile(
                      context,
                      assetIcon: "assets/faq.png",
                      title: "FAQ",
                      onTap: () {
                        Navigator.of(
                          context,
                        ).push(MaterialPageRoute(builder: (_) => FaqScreen()));
                      },
                    ),

                    // =========================
                    // PRIVACY
                    // =========================
                    _drawerTile(
                      context,
                      assetIcon: "assets/privacy.png",
                      title: "Privacy & More",
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PrivacyPolicyScreen(),
                          ),
                        );
                      },
                    ),

                    // =========================
                    // TESTIMONIAL
                    // =========================
                    _drawerTile(
                      context,
                      assetIcon: "assets/testimonial.png",
                      title: "Testimonial",
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => ReviewsScreen()),
                        );
                      },
                    ),

                    // =========================
                    // JSC DROPDOWN
                    // =========================
                    _drawerExpansionTile(
                      assetIcon: "assets/jsc_icon.png",
                      title: "Invest Gold & Silver",
                      isExpanded: isJscExpanded,
                      onExpansionChanged: (value) {
                        setState(() {
                          isJscExpanded = value;

                          // Close GSP when JSC opens
                          if (value) {
                            isGspExpanded = false;
                          }
                        });
                      },
                      children: [
                        _subMenuTile(
                          title: "JSC",
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => JscScreen()),
                            );
                            // Navigator.of(context).push(
                            //   MaterialPageRoute(
                            //     builder: (_) => JscDashboardScreen(),
                            //   ),
                            // );
                          },
                        ),
                        _subMenuTile(
                          title: "GSP",
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => GspScreen()),
                            );
                          },
                        ),
                        // _subMenuTile(
                        //   title: "Bullion Dashboard",
                        //   onTap: () {
                        //     Navigator.of(context).push(
                        //       MaterialPageRoute(
                        //         builder: (_) => JscDashboardScreen(),
                        //       ),
                        //     );
                        //   },
                        // ),
                        // _subMenuTile(
                        //   title: "Future With JSC",
                        //   onTap: () {
                        //     Navigator.of(context).push(
                        //       MaterialPageRoute(builder: (_) => JscScreen()),
                        //     );
                        //   },
                        // ),
                        // _subMenuTile(
                        //   title: "JSC Application Form",
                        //   onTap: () {
                        //     hasJscRegistration
                        //         ? Navigator.push(
                        //             context,
                        //             MaterialPageRoute(
                        //               builder: (_) => const ApplicationForm(
                        //                 isEdit: true,
                        //                 applicationType: 'JSC',
                        //               ),
                        //             ),
                        //           )
                        //         : Navigator.push(
                        //             context,
                        //             MaterialPageRoute(
                        //               builder: (_) => ApplicationForm(
                        //                 applicationType: 'JSC',
                        //               ),
                        //             ),
                        //           );
                        //   },
                        // ),
                      ],
                    ),

                    _drawerTile(
                      context,
                      assetIcon: "assets/brand.png",
                      title: "Brands",
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => BrandScreen()),
                        );
                      },
                    ),

                    // =========================
                    // GSP DROPDOWN
                    // =========================
                    // _drawerExpansionTile(
                    //   assetIcon: "assets/gsp_icon.png",
                    //   title: "GSP",
                    //   isExpanded: isGspExpanded,
                    //   onExpansionChanged: (value) {
                    //     setState(() {
                    //       isGspExpanded = value;

                    //       // Close JSC when GSP opens
                    //       if (value) {
                    //         isJscExpanded = false;
                    //       }
                    //     });
                    //   },
                    //   children: [
                    //     _subMenuTile(
                    //       title: "GSP Dashboard",
                    //       onTap: () {
                    //         Navigator.of(context).push(
                    //           MaterialPageRoute(
                    //             builder: (_) => GspDashboardScreen(),
                    //           ),
                    //         );
                    //       },
                    //     ),
                    //     _subMenuTile(
                    //       title: "Know More About GSP",
                    //       onTap: () {
                    //         Navigator.of(context).push(
                    //           MaterialPageRoute(builder: (_) => GspScreen()),
                    //         );
                    //       },
                    //     ),
                    //     _subMenuTile(
                    //       title: "GSP Application Form",
                    //       onTap: () {
                    //         hasGspRegistration
                    //             ? Navigator.push(
                    //                 context,
                    //                 MaterialPageRoute(
                    //                   builder: (_) => const ApplicationForm(
                    //                     isEdit: true,
                    //                     applicationType: 'GSP',
                    //                   ),
                    //                 ),
                    //               )
                    //             : Navigator.push(
                    //                 context,
                    //                 MaterialPageRoute(
                    //                   builder: (_) => ApplicationForm(
                    //                     applicationType: 'GSP',
                    //                   ),
                    //                 ),
                    //               );
                    //       },
                    //     ),
                    //   ],
                    // ),

                    // const SizedBox(height: 15),

                    // =========================
                    // CURRENCY
                    // =========================
                    Consumer<LanguageProvider>(
                      builder: (context, languageProvider, child) {
                        return _buildLanguageSelector(
                          context,
                          languageProvider,
                        );
                      },
                    ),
                    _drawerTile(
                      context,
                      assetIcon: "assets/wallet.png",
                      title: "Wallet",
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => CustomWallet()),
                        );
                      },
                    ),
                    _drawerTile(
                      context,
                      assetIcon: "assets/career.png",
                      title: "Careers",
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => CareersScreen()),
                        );
                      },
                    ),

                    const SizedBox(height: 30),

                    // =========================
                    // ADDRESS CARD
                    // =========================
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: AppColors.BgGradient,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Image.asset("assets/Address.png"),
                          SizedBox(height: 12),
                          TranslatedText(
                            "10 Anson Road\n"
                            "02-91A International Plaza\n"
                            "Singapore - 079903",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              height: 1.5,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 20),
                          GestureDetector(
                            onTap: () {
                              _openLink(
                                "https://api.whatsapp.com/send/?phone=6583125775&text&type=phone_number&app_absent=0",
                              );
                            },
                            child: Container(
                              color: AppColors.mustard,
                              // decoration: BoxDecoration(
                              //   borderRadius: BorderRadius.circular(5),
                              // ),
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      "assets/wp.png",
                                      height: 30,
                                      width: 30,
                                      // color: AppColors.primaryRed,
                                    ),
                                    SizedBox(height: 8),
                                    TranslatedText(
                                      "+91 8826111355",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Row(
                    //   mainAxisAlignment: MainAxisAlignment.center,
                    //   children: [
                    // Divider(thickness: 2, color: Colors.yellow),
                    SizedBox(
                      width: double.infinity,
                      child: Center(
                        child: TranslatedText(
                          "Connect with Us",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    // Divider(thickness: 2, color: Colors.yellow),
                    //   ],
                    // ),

                    // const SizedBox(height: 8),

                    // Container(height: 1, color: accentGold),
                    const SizedBox(height: 18),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // _socialIcon(
                        //   "assets/telegram.png",
                        //   "https://t.me/YOUR_TELEGRAM_USERNAME", // replace with your link
                        // ),
                        _socialIcon(
                          "assets/fb.png",
                          "https://www.facebook.com/people/Junu-Bullion/61575316200498/",
                        ),
                        _socialIcon(
                          "assets/insta.png",
                          "https://www.instagram.com/junu_bullion/",
                        ),
                        _socialIcon(
                          "assets/youtube.png",
                          "https://www.youtube.com/channel/UC0xAEq7f2gW1EsffESOodVA",
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // EXPANSION TILE - JSC / GSP
  // ============================================================

  // Widget _buildCurrencySelector(BuildContext context) {
  //   const List<String> currencies = [
  //     'USD',
  //     'SGD',
  //     'CAD',
  //     'INR',
  //     'EUR',
  //     'AED',
  //     'CNY',
  //   ];

  //   return Consumer<CurrencyProvider>(
  //     builder: (context, currencyProvider, child) {
  //       return Row(
  //         children: [
  //           Image.asset("assets/currency.png", height: 24, width: 24),

  //           const SizedBox(width: 17),

  //           const Expanded(
  //             child: TranslatedText(
  //               'Currency',
  //               style: TextStyle(
  //                 color: Colors.white,
  //                 fontSize: 16,
  //                 fontWeight: FontWeight.w500,
  //               ),
  //             ),
  //           ),

  //           Container(
  //             height: 38,
  //             padding: const EdgeInsets.symmetric(horizontal: 8),
  //             decoration: BoxDecoration(
  //               color: Colors.white,
  //               borderRadius: BorderRadius.circular(6),
  //             ),
  //             child: DropdownButtonHideUnderline(
  //               child: DropdownButton<String>(
  //                 value: currencies.contains(currencyProvider.selectedCurrency)
  //                     ? currencyProvider.selectedCurrency
  //                     : currencies.first,

  //                 icon: const Icon(
  //                   Icons.keyboard_arrow_down,
  //                   color: Colors.grey,
  //                   size: 20,
  //                 ),

  //                 style: const TextStyle(
  //                   color: Colors.black,
  //                   fontSize: 13,
  //                   fontWeight: FontWeight.w600,
  //                 ),

  //                 onChanged: (String? value) {
  //                   if (value != null) {
  //                     currencyProvider.changeCurrency(value);

  //                     debugPrint('Currency changed to: $value');
  //                   }
  //                 },

  //                 items: currencies.map((currency) {
  //                   return DropdownMenuItem<String>(
  //                     value: currency,
  //                     child: Text(currency),
  //                   );
  //                 }).toList(),
  //               ),
  //             ),
  //           ),
  //         ],
  //       );
  //     },
  //   );
  // }

  Widget _buildLanguageSelector(
    BuildContext context,
    LanguageProvider languageProvider,
  ) {
    final List<Map<String, String>> languages = [
      {'name': 'Arabic', 'code': 'ar'},
      {'name': 'English', 'code': 'en'},
      {'name': 'German', 'code': 'de'},
      {'name': 'Hindi', 'code': 'hi'},
      {'name': 'Italian', 'code': 'it'},
      {'name': 'Spanish', 'code': 'es'},
      {'name': 'Tamil', 'code': 'ta'},
    ];

    return _drawerExpansionTile(
      assetIcon: "assets/lang.png",
      title: "Language",
      isExpanded: false,
      onExpansionChanged: (value) {
        // No additional action needed.
      },
      children: languages.map((language) {
        final String code = language['code']!;
        final String name = language['name']!;

        final bool isSelected =
            languageProvider.selectedLanguage == _getMlKitLanguage(code);

        return InkWell(
          onTap: () async {
            final TranslateLanguage mlKitLanguage = _getMlKitLanguage(code);

            debugPrint('Selected language: $name');
            debugPrint('Language code: $code');

            try {
              await languageProvider.changeLanguage(mlKitLanguage);

              if (!mounted) return;

              debugPrint(
                'Current language: '
                '${languageProvider.selectedLanguageName}',
              );

              setState(() {});
            } catch (e) {
              debugPrint('Language change error: $e');
            }
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            child: Row(
              children: [
                // Gold dot - same as JSC/GSP submenu
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: accentGold,
                    shape: BoxShape.circle,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: TranslatedText(
                    name,
                    style: TextStyle(
                      color: isSelected
                          ? accentGold
                          : Colors.white.withOpacity(0.9),
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),

                if (isSelected)
                  const Icon(Icons.check, color: accentGold, size: 18),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  TranslateLanguage _getMlKitLanguage(String code) {
    switch (code) {
      case 'ar':
        return TranslateLanguage.arabic;

      case 'en':
        return TranslateLanguage.english;

      case 'de':
        return TranslateLanguage.german;

      case 'hi':
        return TranslateLanguage.hindi;

      case 'it':
        return TranslateLanguage.italian;

      case 'es':
        return TranslateLanguage.spanish;

      case 'ta':
        return TranslateLanguage.tamil;

      default:
        return TranslateLanguage.english;
    }
  }

  Widget _drawerExpansionTile({
    IconData? icon,
    String? assetIcon,
    required String title,
    required bool isExpanded,
    required ValueChanged<bool> onExpansionChanged,
    required List<Widget> children,
  }) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        initiallyExpanded: isExpanded,
        onExpansionChanged: onExpansionChanged,

        // =========================
        // LEADING ICON / ASSET
        // =========================
        leading: assetIcon != null
            ? Image.asset(
                assetIcon,
                width: 25,
                height: 25,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.image_not_supported_outlined,
                    color: accentGold,
                    size: 25,
                  );
                },
              )
            : Icon(icon, color: accentGold, size: 25),

        // =========================
        // TITLE
        // =========================
        title: TranslatedText(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w500,
          ),
        ),

        // =========================
        // ARROW
        // =========================
        trailing: Icon(
          isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
          color: accentGold,
        ),

        childrenPadding: const EdgeInsets.only(left: 48, bottom: 8),

        children: children,
      ),
    );
  }

  // ============================================================
  // SUB MENU
  // ============================================================

  Widget _subMenuTile({required String title, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: accentGold,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TranslatedText(
                title,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // NORMAL DRAWER TILE
  // ============================================================

  Widget _drawerTile(
    BuildContext context, {
    IconData? icon,
    String? assetIcon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,

      leading: assetIcon != null
          ? Image.asset(
              assetIcon,
              width: 24,
              height: 24,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.image_not_supported_outlined,
                  color: accentGold,
                  size: 24,
                );
              },
            )
          : Icon(icon, color: accentGold, size: 24),

      title: TranslatedText(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w500,
        ),
      ),

      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }
}

Future<void> _openLink(String url) async {
  final uri = Uri.parse(url);
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    debugPrint('Could not launch $url');
  }
}

Widget _socialIcon(String asset, String url) {
  return InkWell(
    onTap: () => _openLink(url),
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Image.asset(asset, width: 40, height: 40),
    ),
  );
}
