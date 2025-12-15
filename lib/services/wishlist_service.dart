import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart'; // Needed for Color

class WishlistService {
  
  // SAVE / ADD ITEM TO WISHLIST
  static Future<void> addToWishlist(Map<String, dynamic> product) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // We use the product name (or a unique ID if you have it) as the document ID
      // This prevents duplicate entries for the same product
      String docId = product["name"].toString().replaceAll(" ", "_").toLowerCase();

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wishlist')
          .doc(docId)
          .set({
            "name": product["name"],
            "price": product["price"],
            "image": product["image"],
            // Firestore doesn't support Color objects, save as ARGB integer
            // If color is null, default to black (0xFF000000)
            "color": (product["color"] is Color) 
                ? (product["color"] as Color).value 
                : 0xFF000000, 
            "addedAt": DateTime.now(),
          });
    } catch (e) {
      print("Error adding to wishlist: $e");
    }
  }

  // REMOVE ITEM FROM WISHLIST
  static Future<void> removeFromWishlist(String productName) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      String docId = productName.replaceAll(" ", "_").toLowerCase();
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wishlist')
          .doc(docId)
          .delete();
    } catch (e) {
      print("Error removing from wishlist: $e");
    }
  }

  // LOAD WISHLIST (Returns a Future List - useful for initial loading if needed)
  // Note: It is often better to use StreamBuilder in the UI (like we did in the Screen)
  // rather than calling this one-time load function.
  static Future<List<Map<String, dynamic>>> loadWishlist() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wishlist')
          .get();

      return snapshot.docs.map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        return {
          "name": data["name"],
          "price": data["price"],
          "image": data["image"],
          "color": Color(data["color"] ?? 0xFF000000), // Convert int back to Color
        };
      }).toList();
    } catch (e) {
      print("Error loading wishlist: $e");
      return [];
    }
  }
  
  // SAVE ENTIRE LIST (Backwards compatibility helper)
  // This is used if you pass the whole list to save it at once, 
  // but in Firestore it's better to add/remove individual items.
  static Future<void> saveWishlist(List<Map<String, dynamic>> items) async {
    // Loop through and add them all
    for (var item in items) {
      await addToWishlist(item);
    }
  }
}