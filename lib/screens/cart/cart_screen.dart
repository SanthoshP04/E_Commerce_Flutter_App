import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../checkout//checkout_screen.dart';
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  // 🔥 Helper: Update Quantity in Firestore
  Future<void> updateQuantity(String uid, String docId, int newQty) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cart')
        .doc(docId)
        .update({'quantity': newQty});
  }

  // 🔥 Helper: Remove Item from Firestore
  Future<void> removeFromCart(String uid, String docId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cart')
        .doc(docId)
        .delete();
  }

  @override
  Widget build(BuildContext context) {
    // 1. Get current logged-in user
    final user = FirebaseAuth.instance.currentUser;

    // 2. Handle if no user is logged in
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Please log in to view your cart")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Cart"),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      // 3. Listen to the USER'S specific cart collection
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid) // <--- Specific User ID
            .collection('cart')
            .snapshots(),
        builder: (context, snapshot) {
          // A. Loading State
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // B. Error State
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          // C. Empty State
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Your cart is empty"));
          }

          final items = snapshot.data!.docs;

          // 🔥 Calculate Total Price
          double totalPrice = 0;
          for (var item in items) {
            var data = item.data() as Map<String, dynamic>;
            // Parse price string (remove '$' or '₹' if present)
            String priceStr = data['price'].toString().replaceAll(
              RegExp(r'[^0-9.]'),
              '',
            );
            double price = double.tryParse(priceStr) ?? 0;
            int qty = data['quantity'] ?? 1;
            totalPrice += price * qty;
          }

          return Column(
            children: [
              // 4. Cart List
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    var doc = items[index];
                    var data = doc.data() as Map<String, dynamic>;
                    String docId = doc.id;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: ListTile(
                        leading: SizedBox(
                          width: 60,
                          height: 60,
                          child: Image.network(
                            data["image"] ?? "",
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.image_not_supported),
                          ),
                        ),
                        title: Text(data["name"] ?? "Unknown"),
                        subtitle: Text("${data["price"]}"),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Decrease
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () {
                                int currentQty = data["quantity"] ?? 1;
                                if (currentQty > 1) {
                                  updateQuantity(
                                    user.uid,
                                    docId,
                                    currentQty - 1,
                                  );
                                }
                              },
                            ),
                            Text(
                              "${data["quantity"] ?? 1}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            // Increase
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () {
                                int currentQty = data["quantity"] ?? 1;
                                updateQuantity(user.uid, docId, currentQty + 1);
                              },
                            ),
                            // Delete
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => removeFromCart(user.uid, docId),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 5. Total Price Section
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Total: ₹${totalPrice.toStringAsFixed(2)}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    // Inside CartScreen.dart ...
                    ElevatedButton(
                      onPressed: () {
                        // Navigate to Checkout Screen and pass the Total Price
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                CheckoutScreen(totalAmount: totalPrice),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        "Checkout",
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
