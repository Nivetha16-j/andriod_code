import 'dart:convert';
import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:junubullion/routes/app_routes.dart';
import 'package:junubullion/screens/auth/otpscreen.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/custom_button.dart';
import 'package:junubullion/widgets/custom_textfield.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;

  void _showToast(String message, {bool isError = false}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: isError ? AppColors.primaryRed : Colors.green,
      textColor: Colors.white,
    );
  }

  bool _isValidEmail(String email) {
    return RegExp(
      r'^[\w.+\-]+@gmail\.com$',
      caseSensitive: false,
    ).hasMatch(email);
  }

  Future<void> loginUser() async {
    final input = emailController.text.trim();

    if (input.isEmpty) {
      _showToast("Please enter Email or Phone Number", isError: true);
      return;
    }

    // Only digits, spaces, +, -, ( ) means the user typed a phone number.
    final looksLikePhone = RegExp(r'^\+?[0-9\s\-()]+$').hasMatch(input);

    if (!looksLikePhone && !_isValidEmail(input)) {
      _showToast("Please enter a valid email address", isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    log("nooooooooo ${emailController.text.trim()}");

    try {
      final response = await http.post(
        Uri.parse("https://junubullion.com/api/login"),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({"login": emailController.text.trim()}),
      );

      log("response.bodyyyy ${response.body}");

      final responseData = jsonDecode(response.body);

      if (responseData["status"] == true) {
        final type = responseData["type"];

        if (type == "email") {
          Fluttertoast.showToast(
            msg:
                "OTP has been sent to your registered email. Please check your inbox.",
            backgroundColor: Colors.green,
            textColor: Colors.white,
          );

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OTPScreen(
                phoneNumber: "",
                verificationId: "",
                email: emailController.text.trim(),
                isLogin: true,
                loginUser: responseData["data"],
                loginToken: responseData["token"],
              ),
            ),
          );
        } else {
          await sendOtp(
            phoneNumber: emailController.text.trim(),
            user: responseData["data"],
            token: responseData["token"],
          );
        }
      } else if (responseData["message"] == "Customer not found.") {
        _showToast(
          "${responseData["message"]} Try login with a different account.",
          isError: true,
        );
      } else {
        _showToast("Unexpected response from server", isError: true);
      }
    } catch (e) {
      log("errorrrrrrrr ${e.toString()}");

      _showToast("Something went wrong", isError: true);
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> sendOtp({
    required String phoneNumber,
    required Map<String, dynamic> user,
    required String token,
  }) async {
    log("ppppppppppp $phoneNumber.......");
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,

      verificationCompleted: (PhoneAuthCredential credential) async {},

      verificationFailed: (FirebaseAuthException e) {
        _showToast(e.message ?? "OTP Failed", isError: true);
      },

      codeSent: (String verificationId, int? resendToken) {
        _showToast("OTP Sent to this number");

        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OTPScreen(
              phoneNumber: phoneNumber,
              verificationId: verificationId,
              isLogin: true,
              loginUser: user,
              loginToken: token,
            ),
          ),
        );
      },

      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.BgGradient),

        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 25),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/logo/logo.png',
                      width: 100,
                      height: 100,
                      fit: BoxFit.contain,
                    ),
                  ),
                  // const SizedBox(height: 10),
                  Center(
                    child: Text(
                      'Sign In To Your Account',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      "To get full profile and unlimited searches, please login or register.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  CustomTextField(
                    label: "Email or Phone Number",
                    hintText: "Enter Email or Phone Number",
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 20),

                  CustomButton(
                    label: "Log In",
                    height: 50,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    borderRadius: 16,
                    // padding: const EdgeInsets.all(25),
                    isLoading: _isLoading,
                    onPressed: loginUser,
                  ),
                  const SizedBox(height: 20),

                  Center(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 20,
                          color: AppColors.white,
                        ),
                        children: [
                          const TextSpan(
                            text: "Don't have an account yet? ",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppColors.white,
                            ),
                          ),
                          TextSpan(
                            text: 'Register',
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.register,
                                );
                              },

                            style: const TextStyle(
                              color: AppColors
                                  .mustard, // Different color for this word
                              fontWeight: FontWeight.w500,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
