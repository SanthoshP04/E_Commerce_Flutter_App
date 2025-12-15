import 'package:flutter/material.dart';

Image logoWidget(String imageName) {
  return Image.asset(imageName, width: 150, height: 150, color: Colors.white);
}

// ✅ NOW SUPPORTS VALIDATOR
Widget reusableTextField(
  String text,
  IconData icon,
  bool isPasswordType,
  TextEditingController controller, {
  String? Function(String?)? validator,
}) {
  return TextFormField(
    controller: controller,
    obscureText: isPasswordType,
    enableSuggestions: !isPasswordType,
    autocorrect: !isPasswordType,
    cursorColor: Colors.white,
    style: TextStyle(color: Colors.white.withOpacity(0.9)),

    // ⭐ NEW: VALIDATOR SUPPORT
    validator: validator,

    decoration: InputDecoration(
      prefixIcon: Icon(icon, color: Colors.white70),
      labelText: text,
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.9)),
      filled: true,
      floatingLabelBehavior: FloatingLabelBehavior.never,
      fillColor: Colors.white.withOpacity(0.3),

      // Error message style
      errorStyle: const TextStyle(color: Colors.yellowAccent, fontSize: 14),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30.0),
        borderSide: BorderSide.none,
      ),
    ),

    keyboardType: isPasswordType
        ? TextInputType.visiblePassword
        : TextInputType.emailAddress,
  );
}

// BUTTON
Container signInSignUpButton(
  BuildContext context,
  bool isLogin,
  VoidCallback onTap,
) {
  return Container(
    width: MediaQuery.of(context).size.width,
    height: 50,
    margin: const EdgeInsets.fromLTRB(0, 10, 0, 20),

    child: ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        elevation: 3,
      ),
      child: Text(
        isLogin ? "LOG IN" : "SIGN UP",
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
  );
}

String formatFirebaseError(String error) {
  if (error.contains("wrong-password")) {
    return "The password you entered is incorrect.";
  }
  if (error.contains("invalid-credential")) {
    return "Your email or password is incorrect. Please try again.";
  }
  if (error.contains("user-not-found")) {
    return "No account found with this email.";
  }
  if (error.contains("invalid-email")) {
    return "The email address is not valid.";
  }
  if (error.contains("too-many-requests")) {
    return "Too many login attempts. Please try again later.";
  }

  // Default message
  return "Something went wrong. Please try again.";
}

String formatSignupError(String error) {
  if (error.contains("email-already-in-use")) {
    return "This email is already registered. Please use another one.";
  }
  if (error.contains("invalid-email")) {
    return "Please enter a valid email address.";
  }
  if (error.contains("weak-password")) {
    return "Password is too weak. It must be at least 6 characters.";
  }
  if (error.contains("operation-not-allowed")) {
    return "Email/password sign-in is disabled. Enable it in Firebase console.";
  }

  return "Something went wrong. Please try again.";
}
