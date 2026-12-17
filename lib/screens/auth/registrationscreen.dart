import 'dart:developer';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:junubullion/screens/auth/otpscreen.dart';
import 'package:junubullion/services/country_services.dart';
import 'package:junubullion/theme/app_colors.dart';
import 'package:junubullion/widgets/custom_button.dart';
import 'package:junubullion/widgets/custom_textfield.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final countryController = TextEditingController();
  dynamic selectedCountryId;
  late Future<List<Country>> _countriesFuture;
  String selectedCountryDialCode = '';

  @override
  void initState() {
    super.initState();
    _fetchCountries();
  }

  void _fetchCountries() {
    _countriesFuture = CountryService.fetchCountries();
  }

  String? _validateName(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    if (value.trim().length < 2) {
      return '$fieldName must be at least 2 characters';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Email is required';
    }

    final gmailRegex = RegExp(r'^[\w.+\-]+@gmail\.com$', caseSensitive: false);

    if (!gmailRegex.hasMatch(email)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }

    final phone = value.trim();

    final Map<String, int> maxLengths = {
      '+91': 10, // India
      '+1': 10, // Canada
      '+86': 11, // China
      '+971': 9, // UAE
      '+65': 8, // Singapore
      '+886': 10, // Taiwan
    };

    final maxLength = maxLengths[selectedCountryDialCode];

    if (maxLength == null) {
      return 'Country dialing code is unavailable';
    }

    if (!RegExp(r'^[0-9]+$').hasMatch(phone)) {
      return 'Enter numbers only';
    }

    if (phone.length != maxLength) {
      return 'Enter a valid $maxLength-digit phone number';
    }

    return null;
  }

  void _showToast(String message, {bool isError = false}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: isError ? AppColors.primaryRed : Colors.green,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final selectedCountry = (await _countriesFuture).firstWhere(
      (country) => country.id == selectedCountryId,
    );

    if (selectedCountry.dialCode.isEmpty) {
      setState(() => _isLoading = false);
      _showToast("Country dialing code is unavailable.", isError: true);
      return;
    }

    final String fullPhoneNumber =
        '$selectedCountryDialCode${phoneController.text.trim()}';

    // final String fullPhoneNumber = phoneController.text.trim();
    final String email = emailController.text.trim();

    log(
      "Submitting registration pre-check. Full Phone: $fullPhoneNumber, Email: $email, Country ID: $selectedCountryId",
    );

    try {
      final url = Uri.parse("https://junubullion.com/api/register");

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          "name":
              "${firstNameController.text.trim()} ${lastNameController.text.trim()}",
          "email": email,
          "phone_number": fullPhoneNumber,
          "country_id": selectedCountryId,
          "address": countryController.text,
        }),
      );

      log("Check Status Code: ${response.statusCode}.......$response");

      final Map<String, dynamic> responseData = jsonDecode(response.body);

      if (responseData.containsKey('errors') && responseData['errors'] is Map) {
        final errors = responseData['errors'] as Map<String, dynamic>;

        final bool emailExists =
            errors.containsKey('email') &&
            errors['email'] is List &&
            (errors['email'] as List).isNotEmpty;

        final bool phoneExists =
            errors.containsKey('phone_number') &&
            errors['phone_number'] is List &&
            (errors['phone_number'] as List).isNotEmpty;

        if (mounted) {
          setState(() => _isLoading = false);

          if (emailExists && phoneExists) {
            _showToast(
              "Email and Phone number already exist. Try login.",
              isError: true,
            );
            return;
          }

          if (emailExists) {
            _showToast(
              "Email already exists. Try login with the same email.",
              isError: true,
            );
            return;
          }

          if (phoneExists) {
            _showToast(
              "Phone number already exists. Try login with the same Phone number.",
              isError: true,
            );
            return;
          }
        }
      }

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: fullPhoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) {},
        verificationFailed: (FirebaseAuthException e) {
          log("Firebase Phone Auth Failed: ${e.message}");
          if (mounted) {
            setState(() => _isLoading = false);
            _showToast(
              e.message ?? "Phone verification failed.",
              isError: true,
            );
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          log("Firebase OTP code sent.");

          if (mounted) {
            setState(() => _isLoading = false);

            _showToast("OTP sent");

            log("Navigating to OTP verification.");

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => OTPScreen(
                  phoneNumber: fullPhoneNumber,
                  verificationId: verificationId,
                  email: email,
                  countryId: selectedCountryId,
                  fname: firstNameController.text.trim(),
                  lname: lastNameController.text.trim(),
                ),
              ),
            );
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (mounted) {
            setState(() => _isLoading = false);
          }
        },
      );
    } catch (e) {
      log("Error checking user existence: $e");
      if (mounted) {
        setState(() => _isLoading = false);
        _showToast("An error occurred. Please try again.", isError: true);
      }
    }
  }

  Widget _buildCountryDropdown() {
    return FutureBuilder<List<Country>>(
      future: _countriesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFieldLabel("Country"),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.lightRed, // Same background as other fields
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.lightRed),
                ),
                child: const Row(
                  children: [
                    SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text(
                      "Loading countries...",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        if (snapshot.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFieldLabel("Country"),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Failed to load countries',
                      style: TextStyle(color: AppColors.primaryRed),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () {
                      setState(() {
                        _fetchCountries();
                      });
                    },
                  ),
                ],
              ),
            ],
          );
        }

        final countries = snapshot.data ?? [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel("Country"),
            const SizedBox(height: 8),
            DropdownButtonFormField<dynamic>(
              initialValue: selectedCountryId,
              dropdownColor: Colors.white,
              hint: const Text(
                "Select Country",
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
              selectedItemBuilder: (BuildContext context) {
                return countries.map((Country country) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      country.name,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  );
                }).toList();
              },
              style: const TextStyle(color: AppColors.white, fontSize: 14),
              icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.lightRed, // Light gray field fill
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.lightRed),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.lightRed),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.lightRed),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.primaryRed),
                ),
              ),
              items: countries.map((Country country) {
                return DropdownMenuItem<dynamic>(
                  value: country.id,
                  child: Text(
                    country.name,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.black,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (newValue) {
                setState(() {
                  selectedCountryId = newValue;

                  final selectedCountry = countries.firstWhere(
                    (c) => c.id == newValue,
                  );

                  countryController.text = selectedCountry.name;
                  selectedCountryDialCode = selectedCountry.dialCode;

                  // Clear previously entered phone number
                  phoneController.clear();

                  log("Selected: ${selectedCountry.name}");
                  log("Dial code: ${selectedCountryDialCode}");
                });
              },
              validator: (val) {
                if (val == null) {
                  return "Country is required";
                }
                return null;
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildFieldLabel(String label) {
    return RichText(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
        children: const [
          TextSpan(
            text: ' *',
            style: TextStyle(
              color: AppColors.primaryRed,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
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
              child: Form(
                key: _formKey,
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

                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.pinkBg.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.limeYellow),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Special Welcome Offer!",
                                  style: TextStyle(
                                    color: AppColors.limeYellow,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Image.asset("assets/reg.png"),
                              ],
                            ),

                            const SizedBox(height: 4),
                            Text(
                              "GET 10 GRAMS OF SILVER FREE!",
                              style: TextStyle(
                                color: AppColors.lightYellow,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Register with Junu Bullion and get 10 grams of silver credited automatically to your GSP wallet.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Limited Period Offer: 20 Nov 2026 - 20 Jan 2027.",
                              style: TextStyle(
                                color: AppColors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'Sign Up To Your Account',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          color: AppColors.white,
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    Center(
                      child: const Text(
                        "Fill the form below to create an account",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.white,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    CustomTextField(
                      label: "First Name",
                      hintText: "Enter First Name",
                      controller: firstNameController,
                      validator: (val) => _validateName(val, "First Name"),
                    ),

                    const SizedBox(height: 20),

                    CustomTextField(
                      label: "Last Name",
                      hintText: "Enter Last Name",
                      controller: lastNameController,
                      validator: (val) => _validateName(val, "Last Name"),
                    ),

                    const SizedBox(height: 20),

                    CustomTextField(
                      label: "Email",
                      hintText: "Enter Email",
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                    ),

                    const SizedBox(height: 20),

                    _buildCountryDropdown(),

                    const SizedBox(height: 20),

                    CustomTextField(
                      label: "Phone Number",
                      hintText: "Enter Phone Number",
                      controller: phoneController,
                      keyboardType: TextInputType.number,
                      maxLength:
                          selectedCountryDialCode == '+91' ||
                              selectedCountryDialCode == '+1' ||
                              selectedCountryDialCode == '+886'
                          ? 10
                          : selectedCountryDialCode == '+86'
                          ? 11
                          : selectedCountryDialCode == '+971'
                          ? 9
                          : selectedCountryDialCode == '+65'
                          ? 8
                          : null,
                      prefixText: selectedCountryDialCode,
                      helperText: "Enter phone number without country code",
                      validator: _validatePhone,
                    ),

                    const SizedBox(height: 25),

                    CustomButton(
                      label: "Sign Up",
                      fontSize: 20,
                      height: 50,
                      borderRadius: 16,
                      fontWeight: FontWeight.w700,
                      isLoading: _isLoading,
                      onPressed: _submitForm,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
