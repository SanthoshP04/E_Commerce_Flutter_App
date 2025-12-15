import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Ensure these imports match your actual file structure
import 'package:flutter_application_2/reusable_widgets/reusable_widget.dart';
import 'package:flutter_application_2/screens/auth/signup_screen.dart';
import 'package:flutter_application_2/screens/home/home_screen.dart';
import 'package:flutter_application_2/screens/admin/admin_screen.dart';
import 'package:flutter_application_2/utils/color_util.dart';

class SigninScreen extends StatefulWidget {
  const SigninScreen({super.key});

  @override
  State<SigninScreen> createState() => _SigninScreenState();
}

class _SigninScreenState extends State<SigninScreen> {
  final TextEditingController _emailTextController = TextEditingController();
  final TextEditingController _passwordTextController = TextEditingController();
  
  // Form key is required for validation
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _emailTextController.dispose();
    _passwordTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              hexStringToColor("#FF5733"),
              hexStringToColor("#900C3F"),
              hexStringToColor("#581845"),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.of(context).size.height * 0.2,
              20,
              0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                children: <Widget>[
                  logoWidget("assets/images/user.png"),
                  const SizedBox(height: 30),

                  /// EMAIL FIELD
                  // Note: Your reusableTextField must support the 'validator' property 
                  // for this to work. If it doesn't, you need to edit reusable_widget.dart
                  reusableTextField(
                    "Enter Email",
                    Icons.person_outline,
                    false,
                    _emailTextController,
                    // Pass validator if your widget supports it
                    // validator: (value) { ... } 
                  ),
                  
                  const SizedBox(height: 30),

                  /// PASSWORD FIELD
                  reusableTextField(
                    "Enter Password",
                    Icons.lock_outline,
                    true,
                    _passwordTextController,
                  ),

                  const SizedBox(height: 20),

                  /// SIGN IN BUTTON
                  signInSignUpButton(context, true, () {
                    // 1. Basic Validation locally
                    if (_emailTextController.text.isEmpty || 
                        _passwordTextController.text.isEmpty) {
                      showErrorDialog("Please enter both email and password.");
                      return;
                    }
                    
                    // 2. Call Sign In
                    signIn();
                  }),

                  signUpOption(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 🔥 SIGN IN FUNCTION WITH ADMIN CHECK
  void signIn() async {
    // Show loading indicator (optional but recommended)
    showDialog(
      context: context, 
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator())
    );

    String email = _emailTextController.text.trim();
    String password = _passwordTextController.text.trim();

    try {
      // 1. Authenticate with Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      User? user = userCredential.user;

      // Close the loading indicator
      if (mounted) Navigator.pop(context); 

      if (user != null) {
        // 2. Fetch User Document from Firestore
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          // 3. Safe Data Casting
          Map<String, dynamic> data = userDoc.data() as Map<String, dynamic>;
          String role = data["role"] ?? "user";

          if (!mounted) return;

          // 4. Role-Based Navigation
          if (role == "admin") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const AdminScreen()),
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const HomeScreen()),
            );
          }
        } else {
          // Document doesn't exist (Data integrity issue)
          showErrorDialog("User record not found in database.");
        }
      }
    } on FirebaseAuthException catch (e) {
      // Close loading indicator if error occurs
      if (mounted) Navigator.pop(context);
      
      String errorMessage = "Login failed";
      if (e.code == 'user-not-found') {
        errorMessage = "No user found for that email.";
      } else if (e.code == 'wrong-password') {
        errorMessage = "Wrong password provided.";
      }
      showErrorDialog(errorMessage);
    } catch (e) {
      if (mounted) Navigator.pop(context);
      showErrorDialog("Error: ${e.toString()}");
    }
  }

  // 💥 BEAUTIFUL CUSTOM ERROR POPUP
  void showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: Colors.white,
          title: Row(
            children: const [
              Icon(Icons.error_outline, color: Colors.red, size: 28),
              SizedBox(width: 10),
              Text(
                "Login Error",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(message, style: const TextStyle(fontSize: 16)),
          actions: [
            TextButton(
              child: const Text(
                "OK",
                style: TextStyle(color: Colors.red, fontSize: 16),
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        );
      },
    );
  }

  /// SIGN UP TEXT BUTTON
  Row signUpOption() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          "Don't have an account?",
          style: TextStyle(color: Colors.white70),
        ),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SignupScreen()),
            );
          },
          child: const Text(
            " Sign Up",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}