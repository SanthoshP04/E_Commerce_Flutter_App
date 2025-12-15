import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CartService {
  final user = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Add item to cart
  Future<void> addToCart(Map<String, dynamic> product) async {
    final cartRef = _db
        .collection("carts")
        .doc(user!.uid)
        .collection("items")
        .doc(product["id"]);

    final doc = await cartRef.get();

    if (doc.exists) {
      // Increase quantity
      await cartRef.update({
        "quantity": doc["quantity"] + 1,
      });
    } else {
      // Add new
      await cartRef.set({
        "id": product["id"],
        "name": product["name"],
        "price": product["price"],
        "image": product["image"],
        "quantity": 1,
      });
    }
  }

  // Update quantity
  Future<void> updateQuantity(String productId, int qty) async {
    final cartRef = _db
        .collection("carts")
        .doc(user!.uid)
        .collection("items")
        .doc(productId);

    if (qty > 0) {
      await cartRef.update({"quantity": qty});
    } else {
      await cartRef.delete(); // remove if zero
    }
  }

  // Remove item
  Future<void> removeFromCart(String productId) async {
    await _db
        .collection("carts")
        .doc(user!.uid)
        .collection("items")
        .doc(productId)
        .delete();
  }

  // Get cart items
  Stream<QuerySnapshot> getCartItems() {
    return _db
        .collection("carts")
        .doc(user!.uid)
        .collection("items")
        .snapshots();
  }
}
