import 'dart:convert';
import 'dart:developer';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:junubullion/services/session_manager.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/investment_popup.dart';

class OTPScreen extends StatefulWidget {
  final String phoneNumber;
  final String verificationId;
  final String? email;
  final int? countryId;
  final String? fname;
  final String? lname;
  final bool isLogin;
  final Map<String, dynamic>? loginUser;
  final String? loginToken;

  const OTPScreen({
    super.key,
    required this.phoneNumber,
    required this.verificationId,
    this.email,
    this.countryId,
    this.fname,
    this.lname,
    this.isLogin = false,
    this.loginUser,
    this.loginToken,
  });

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  static const String _api = "https://junubullion.com/api";

  final _emailOtp = TextEditingController();
  final _phoneOtp = TextEditingController();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();

  bool _phoneVerified = false;
  bool _emailVerified = false;
  bool _isLoading = false;

  bool get _hasEmail => widget.email != null && widget.email!.isNotEmpty;

  // Registration: both. Login: only the method the user logged in with.
  bool get _showEmail => _hasEmail;
  bool get _showPhone => !widget.isLogin || !_hasEmail;

  @override
  void dispose() {
    _emailOtp.dispose();
    _phoneOtp.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _showToast(String message, {bool isError = false}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: isError ? AppColors.primaryRed : Colors.green,
      textColor: Colors.white,
      fontSize: 14.0,
    );
  }

  Future<Map<String, dynamic>> _post(
    String url,
    Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse(url),
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: jsonEncode(body),
    );
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Shows the loader and handles errors for every network action.
  Future<void> _run(Future<void> Function() action) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      _showToast(e.message ?? "Invalid OTP", isError: true);
    } catch (e) {
      log("OTP error: $e");
      _showToast("Something went wrong", isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _isComplete(TextEditingController controller) {
    if (controller.text.length == 6) return true;
    _showToast("Please enter a complete 6-digit OTP", isError: true);
    return false;
  }

  void _goHome({bool showPopup = false}) {
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, "/home", (route) => false);
    if (showPopup) InvestmentPopupManager.scheduleAfterHome();
  }

  /// Shows the email "Verified" badge long enough to be seen.
  Future<void> _showEmailVerified() async {
    if (!_showEmail || !mounted) return;
    FocusScope.of(context).unfocus();
    setState(() => _emailVerified = true);
    await Future.delayed(const Duration(milliseconds: 1500));
  }

  /// Single entry point for the Verify button.
  Future<void> _verify() async {
    if (_showPhone && !_phoneVerified && !_isComplete(_phoneOtp)) return;
    if (_showEmail && !_isComplete(_emailOtp)) return;

    await _run(() async {
      // Firebase checks the SMS code. It is skipped on a retry, because the
      // phone is already verified at that point.
      if (_showPhone && !_phoneVerified) {
        final credential = PhoneAuthProvider.credential(
          verificationId: widget.verificationId,
          smsCode: _phoneOtp.text,
        );
        await FirebaseAuth.instance.signInWithCredential(credential);
        if (mounted) setState(() => _phoneVerified = true);
      }

      if (!widget.isLogin) {
        await _completeRegistration();
      } else if (_showEmail) {
        await _loginWithEmail();
      } else {
        await _loginWithPhone();
      }
    });
  }

  Future<void> _loginWithEmail() async {
    final data = await _post("$_api/verify-login-otp", {
      "email": widget.email,
      "otp": _emailOtp.text,
    });

    if (data["status"] != true) {
      _showToast(data["message"] ?? "Invalid OTP", isError: true);
      return;
    }

    await SessionManager.saveLogin(user: data["data"], token: data["token"]);
    _showToast("Login Successful");
    await _showEmailVerified();
    _goHome(showPopup: true);
  }

  Future<void> _loginWithPhone() async {
    if (widget.loginUser != null && widget.loginToken != null) {
      await SessionManager.saveLogin(
        user: widget.loginUser!,
        token: widget.loginToken!,
      );
    }
    _showToast("Login Successful");
    _goHome(showPopup: true);
  }

  Future<void> _completeRegistration() async {
    final firebaseToken = await FirebaseAuth.instance.currentUser?.getIdToken(
      true,
    );
    if (firebaseToken == null) {
      throw Exception("Unable to get Firebase token");
    }

    final data = await _post("$_api/verify-register-otp", {
      "name": "${widget.fname ?? ""} ${widget.lname ?? ""}".trim(),
      "email": widget.email ?? "",
      "phone_number": widget.phoneNumber,
      "country_id": widget.countryId,
      "address": "",
      "firebase_token": firebaseToken,
      "email_otp": _emailOtp.text,
    });

    log("data reg: $data......${data['status']}......${data['response']}");

    if (data["status"] != true) {
      _showToast(data["message"] ?? "Registration failed", isError: true);
      return;
    }

    await SessionManager.saveLogin(user: data["data"], token: data["token"]);
    _showToast("Registration Successful");
    await _showEmailVerified();
    _goHome();
  }

  String _maskEmail(String email) {
    final at = email.indexOf('@');
    if (at < 1) return email;
    return "${email[0]}****${email.substring(at)}";
  }

  String _maskPhone(String phone) {
    final clean = phone.replaceAll(' ', '');
    if (clean.length < 8) return clean;
    final code = clean.length > 10 ? clean.substring(0, clean.length - 10) : "";
    return "$code ******${clean.substring(clean.length - 4)}".trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.BgGradient),
        child: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  top: 50,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Verify Your Account",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _showEmail && _showPhone
                          ? "We have sent verification codes to your email and mobile number."
                          : "We have sent a verification code to your ${_showEmail ? "email" : "mobile number"}.",
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.white,
                      ),
                    ),
                    if (_showEmail)
                      _section(
                        title: "Email Verification",
                        target: _maskEmail(widget.email!),
                        controller: _emailOtp,
                        focusNode: _emailFocus,
                        // Confirmed by the server only when Verify succeeds.
                        verified: _emailVerified,
                      ),
                    if (_showPhone)
                      _section(
                        title: "Mobile Verification",
                        target: _maskPhone(widget.phoneNumber),
                        controller: _phoneOtp,
                        focusNode: _phoneFocus,
                        verified: _phoneVerified,
                      ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: _button("Verify", _verify),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(color: AppColors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isLoading && !_emailVerified)
                Container(
                  color: Colors.black.withOpacity(0.3),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryRed,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required String target,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool verified,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 32),
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: verified ? Colors.green.shade50 : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                verified ? "Verified" : "Pending",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: verified
                      ? Colors.green.shade700
                      : Colors.deepOrange.shade800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(target, style: const TextStyle(color: AppColors.white)),
        const SizedBox(height: 12),
        _otpInput(controller, focusNode, verified),
        const SizedBox(height: 12),
        if (verified)
          Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 16,
                color: Colors.green.shade700,
              ),
              const SizedBox(width: 6),
              Text(
                identical(controller, _emailOtp)
                    ? "Email OTP verified successfully"
                    : "Mobile OTP verified successfully",
                style: TextStyle(fontSize: 13, color: Colors.green.shade700),
              ),
            ],
          ),
      ],
    );
  }

  /// Six boxes showing the digits, with an invisible text field on top.
  Widget _otpInput(
    TextEditingController controller,
    FocusNode focusNode,
    bool verified,
  ) {
    return SizedBox(
      height: 48,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([controller, focusNode]),
            builder: (context, _) {
              final code = controller.text;
              // Box that holds the cursor: the next empty one, or the last.
              final active = code.length < 6 ? code.length : 5;

              return Row(
                children: List.generate(6, (i) {
                  final digit = i < code.length ? code[i] : "";
                  final hasCursor =
                      focusNode.hasFocus && !verified && i == active;

                  return Expanded(
                    child: Container(
                      height: 48,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.lightRed,
                        border: Border.all(
                          color: const Color.fromRGBO(255, 255, 255, 0.5),
                          width: hasCursor ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            digit,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.white,
                            ),
                          ),
                          if (hasCursor) const _BlinkingCursor(),
                        ],
                      ),
                    ),
                  );
                }),
              );
            },
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                readOnly: verified,
                showCursor: false,
                enableInteractiveSelection: false,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                expands: true,
                maxLines: null,
                // Keep typing and backspace at the end of the code.
                onTap: () => controller.selection = TextSelection.collapsed(
                  offset: controller.text.length,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(String label, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: _isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryRed,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label),
    );
  }
}

class _BlinkingCursor extends StatefulWidget {
  const _BlinkingCursor();

  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _blink,
      child: Container(width: 2, height: 20, color: AppColors.white),
    );
  }
}
