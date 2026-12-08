import 'dart:async';
import 'dart:developer';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:junubullion/providers/account_provider.dart';
import 'package:junubullion/screens/main_screen.dart';
import 'package:junubullion/widgets/custom_translated_text.dart';
import 'package:junubullion/widgets/home/custom_bottomnavigationbar.dart';
import 'package:junubullion/widgets/home/custom_drawer.dart';
import 'package:junubullion/widgets/home/custom_appbar.dart';
import 'package:provider/provider.dart';

class AccountDetailsScreen extends StatefulWidget {
  const AccountDetailsScreen({super.key});

  @override
  State<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<AccountDetailsScreen> {
  TextEditingController nameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController phoneController = TextEditingController();
  TextEditingController currentPasswordController = TextEditingController();
  TextEditingController newPasswordController = TextEditingController();
  TextEditingController confirmPasswordController = TextEditingController();

  String fToken = "";

  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentIndex = 3;

  void _switchToTab(int index) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => MainScreen(initialIndex: index)),
      (route) => false,
    );
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<AccountProvider>();

      await provider.fetchAccountDetails();

      if (!mounted) return;

      nameController.text = provider.name;
      emailController.text = provider.email;
      phoneController.text = provider.phone;

      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    debugPrint("Account screen build");
    return Scaffold(
      key: scaffoldKey,
      drawer: const CustomDrawer(),
      appBar: CustomAppBar(scaffoldKey: scaffoldKey),
      bottomNavigationBar: CustomBottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _switchToTab,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.BgGradient),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TranslatedText(
                "Account Details",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.white,
                ),
              ),

              const SizedBox(height: 24),

              buildTextField(label: "Name", controller: nameController),

              const SizedBox(height: 18),

              buildTextField(
                label: "Email",
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
              ),

              const SizedBox(height: 18),

              buildTextField(
                label: "Phone Number",
                controller: phoneController,
                keyboardType: TextInputType.phone,
                readOnly: true,
                suffix: TextButton(
                  onPressed: _changePhone,
                  child: const TranslatedText(
                    "Change",
                    style: TextStyle(color: AppColors.mustard),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              Consumer<AccountProvider>(
                builder: (context, provider, child) {
                  return buildButton(
                    text: provider.isLoading ? "Saving..." : "Save Changes",
                    onPressed: provider.isLoading
                        ? () {}
                        : () async {
                            final success = await provider.updateAccountDetails(
                              name: nameController.text.trim(),
                              email: emailController.text.trim(),
                              phone: phoneController.text.trim(),
                              firebase_token: fToken
                                  .toString(), // pass it if your API can verify it
                            );

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: TranslatedText(
                                  success
                                      ? "Account updated successfully"
                                      : "Failed to update account",
                                  style: TextStyle(color: AppColors.white),
                                ),
                              ),
                            );
                          },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _prompt(String title, String hint, TextInputType type) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: TranslatedText(title),
        content: TextField(
          controller: c,
          keyboardType: type,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const TranslatedText("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const TranslatedText("OK"),
          ),
        ],
      ),
    );
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: TranslatedText(msg)));
  }

  Future<void> _changePhone() async {
    final auth = FirebaseAuth.instance;

    final newPhone = await _prompt(
      "New phone number",
      "+919876543210",
      TextInputType.phone,
    );
    if (newPhone == null ||
        newPhone.isEmpty ||
        newPhone == phoneController.text.trim())
      return;

    final verificationId = Completer<String>();
    PhoneAuthCredential? autoCredential; // Android may auto-read the SMS

    await auth.verifyPhoneNumber(
      phoneNumber: newPhone, // must include country code
      timeout: const Duration(seconds: 60),
      verificationCompleted: (cred) => autoCredential = cred,
      verificationFailed: (e) {
        if (!verificationId.isCompleted) verificationId.completeError(e);
      },
      codeSent: (id, _) {
        if (!verificationId.isCompleted) verificationId.complete(id);
      },
      codeAutoRetrievalTimeout: (_) {},
    );

    try {
      final id = await verificationId.future;

      PhoneAuthCredential credential;
      if (autoCredential != null) {
        credential = autoCredential!;
      } else {
        if (!mounted) return;
        final otp = await _prompt(
          "Enter OTP",
          "6-digit code",
          TextInputType.number,
        );
        if (otp == null || otp.isEmpty) return;
        credential = PhoneAuthProvider.credential(
          verificationId: id,
          smsCode: otp,
        );
      }

      // 1. Update Firebase
      await auth.currentUser!.updatePhoneNumber(credential);

      // 2. Fresh token containing the new number (send this to your backend)
      final idToken = await auth.currentUser!.getIdToken(true);

      fToken = idToken.toString(); // Store the token for later use

      // 3. Sync backend
      if (!mounted) return;
      final provider = context.read<AccountProvider>();
      final ok = await provider.updateAccountDetails(
        name: nameController.text.trim(),
        email: emailController.text.trim(),
        phone: newPhone,
        firebase_token: fToken, // pass it if your API can verify it
      );

      if (!mounted) return;
      if (ok) {
        phoneController.text = newPhone;
        _toast("Phone number updated");
      } else {
        _toast("Number verified, but saving failed. Please try again.");
      }
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'requires-recent-login':
          _toast("Please log in again, then retry.");
          break;
        case 'credential-already-in-use':
          _toast("This number is already used by another account.");
          break;
        case 'invalid-verification-code':
          _toast("Wrong OTP.");
          break;
        default:
          _toast(e.message ?? "Could not update phone number.");
      }
    } catch (e) {
      _toast("Could not update phone number.");
    }
  }
}

Widget buildButton({required String text, VoidCallback? onPressed}) {
  return SizedBox(
    height: 46,
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.mustard,
        disabledBackgroundColor: Colors.grey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: TranslatedText(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    ),
  );
}

Widget buildTextField({
  required String label,
  required TextEditingController controller,
  bool obscure = false,
  TextInputType keyboardType = TextInputType.text,
  bool readOnly = false,
  Widget? suffix, // new
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TranslatedText(
        label,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: controller,
        obscureText: obscure,
        readOnly: readOnly,
        keyboardType: keyboardType,
        style: TextStyle(color: AppColors.white),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white.withOpacity(0.10),
          suffixIcon: suffix, // new
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
        ),
      ),
    ],
  );
}
