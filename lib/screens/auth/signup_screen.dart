import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
// 1. REMOVED Firebase Storage Import
// 2. ADDED Cloudinary Import
import 'package:cloudinary_public/cloudinary_public.dart';

import 'package:flutter_application_2/reusable_widgets/reusable_widget.dart';
import 'package:flutter_application_2/screens/auth/signin_screen.dart';
import 'package:flutter_application_2/utils/color_util.dart';
import 'package:flutter_application_2/screens/home/home_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _userNameTextController = TextEditingController();
  final TextEditingController _emailTextController = TextEditingController();
  final TextEditingController _passwordTextController = TextEditingController();

  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  // ☁️ 3. CONFIGURE CLOUDINARY
  // REPLACE THESE WITH YOUR ACTUAL VALUES FROM CLOUDINARY DASHBOARD
  final cloudinary = CloudinaryPublic('dybfo9itn', 'ml_default', cache: false);

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  @override
  void dispose() {
    _userNameTextController.dispose();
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
            padding: const EdgeInsets.fromLTRB(20, 80, 20, 0),
            child: Column(
              children: <Widget>[
                const SizedBox(height: 20),

                // 📸 IMAGE PICKER UI
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.white24,
                      backgroundImage: _imageFile != null
                          ? FileImage(_imageFile!)
                          : const AssetImage("assets/images/user.png")
                                as ImageProvider,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: const CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.deepOrange,
                          child: Icon(Icons.camera_alt, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                reusableTextField(
                  "Enter Username",
                  Icons.person_outline,
                  false,
                  _userNameTextController,
                ),
                const SizedBox(height: 20),
                reusableTextField(
                  "Enter Email ID",
                  Icons.email_outlined,
                  false,
                  _emailTextController,
                ),
                const SizedBox(height: 20),
                reusableTextField(
                  "Enter Password",
                  Icons.lock_outline,
                  true,
                  _passwordTextController,
                ),
                const SizedBox(height: 20),

                signInSignUpButton(context, false, () async {
                  String email = _emailTextController.text.trim();
                  String password = _passwordTextController.text.trim();
                  String username = _userNameTextController.text.trim();

                  // 1. Validation
                  if (email.isEmpty || password.isEmpty || username.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("All fields are required")),
                    );
                    return;
                  }

                  void showErrorDialog(String message) {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text("Error"),
                        content: Text(message),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text("OK"),
                          ),
                        ],
                      ),
                    );
                  }

                  try {
                    // 2. Create User in Auth
                    UserCredential userCredential = await FirebaseAuth.instance
                        .createUserWithEmailAndPassword(
                          email: email,
                          password: password,
                        );

                    User? user = userCredential.user;

                    if (user != null) {
                      String imageUrl = "";

                      // ☁️ 4. UPLOAD IMAGE TO CLOUDINARY (Replacing Firebase Storage Logic)
                      if (_imageFile != null) {
                        try {
                          CloudinaryResponse
                          response = await cloudinary.uploadFile(
                            CloudinaryFile.fromFile(
                              _imageFile!.path,
                              resourceType: CloudinaryResourceType.Image,
                              folder:
                                  "user_profiles", // Optional folder in Cloudinary
                            ),
                          );

                          // Get the public URL
                          imageUrl = response.secureUrl;
                        } on CloudinaryException catch (e) {
                          print("Cloudinary upload failed: ${e.message}");
                          // Optional: Show error dialog here if upload fails
                        }
                      }

                      // 5. Update Display Name
                      await user.updateDisplayName(username);

                      // 6. 💾 SAVE TO FIRESTORE (Saving the Cloudinary URL)
                      await FirebaseFirestore.instance
                          .collection("users")
                          .doc(user.uid)
                          .set({
                            "uid": user.uid,
                            "username": username,
                            "email": email,
                            "profileImage":
                                imageUrl, // Stores: https://res.cloudinary.com/...
                            "role": "user",
                            "phone": "",
                            "createdAt": DateTime.now(),
                          });

                      if (context.mounted) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => const HomeScreen()),
                        );
                      }
                    }
                  } on FirebaseAuthException catch (e) {
                    showErrorDialog(e.message ?? "Error occurred");
                  } catch (e) {
                    showErrorDialog(e.toString());
                  }
                }),

                const SizedBox(height: 20),
                signinOption(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Row signinOption() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          "Already have an account? ",
          style: TextStyle(color: Colors.white70),
        ),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SigninScreen()),
            );
          },
          child: const Text(
            "Sign In",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
