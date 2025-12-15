import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../products/wishlist_screen.dart';
import '../cart/cart_screen.dart';

class ProductDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int selectedImageIndex = 0;
  late List<String> images;

  @override
  void initState() {
    super.initState();

    if (widget.product['images'] != null &&
        (widget.product['images'] as List).isNotEmpty) {
      images = List<String>.from(widget.product['images']);
    } else if (widget.product['image'] != null &&
        widget.product['image'].toString().isNotEmpty) {
      images = [widget.product['image']];
    } else {
      images = [];
    }

    selectedImageIndex = images.isNotEmpty ? 0 : -1;
  }

  // 🔹 Check if product is in wishlist (Real-time)
  Stream<bool> isInWishlistStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(false);

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(widget.product['id'])
        .snapshots()
        .map((doc) => doc.exists);
  }

  // 🔹 Toggle Wishlist (Add/Remove)
  Future<void> toggleWishlist() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please log in to use wishlist"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(widget.product['id']);

    final snapshot = await docRef.get();

    if (snapshot.exists) {
      await docRef.delete();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Removed from Wishlist")));
      }
    } else {
      await docRef.set({
        'id': widget.product['id'],
        'name': widget.product['name'],
        'price': widget.product['price'],
        'image': images.isNotEmpty ? images[0] : '',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Added to Wishlist"),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  // 🔹 Add product to Firestore cart
  Future<void> addToCart(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please log in to add to cart"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final cartRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('cart')
        .doc(widget.product['id']);

    final snapshot = await cartRef.get();

    if (snapshot.exists) {
      int currentQty = snapshot.data()?['quantity'] ?? 1;
      await cartRef.update({'quantity': currentQty + 1});
    } else {
      await cartRef.set({
        'id': widget.product['id'],
        'name': widget.product['name'],
        'price': widget.product['price'],
        'image': images.isNotEmpty ? images[0] : '',
        'quantity': 1,
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("${widget.product['name']} added to cart!"),
        backgroundColor: Colors.green,
      ),
    );
  }

  // 🔹 Safe Main Image Widget
  Widget buildMainImage() {
    if (images.isEmpty || selectedImageIndex == -1) {
      return const Icon(
        Icons.image_not_supported,
        size: 80,
        color: Color.fromARGB(255, 247, 247, 247),
      );
    }
    return Image.network(images[selectedImageIndex], fit: BoxFit.contain);
  }

  // 🔹 Fullscreen Image Viewer
  void openFullScreenImage(String imageUrl) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: InteractiveViewer(
            child: Image.network(imageUrl, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.product["name"] ?? "Details"),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border, color: Colors.black),
            tooltip: "Wishlist",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WishlistScreen()),
              );
            },
          ),
          // 🛒 CART ICON (Wishlist removed from here)
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start, // Align children to left
          children: [
            // 🔹 MAIN IMAGE
            GestureDetector(
              onTap: () {
                if (images.isNotEmpty && selectedImageIndex != -1) {
                  openFullScreenImage(images[selectedImageIndex]);
                }
              },
              child: Container(
                height: 260,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: buildMainImage(),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 🔹 THUMBNAILS
            if (images.isNotEmpty)
              SizedBox(
                height: 70,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedImageIndex = index;
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 10),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: selectedImageIndex == index
                                ? Colors.deepOrange
                                : Colors.transparent,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[50],
                        ),
                        child: Image.network(
                          images[index],
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 20),

            // 🔹 HEADER ROW: Name & Price (Left) + Wishlist (Right)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name and Price
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product["name"] ?? "",
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "₹${widget.product["price"]}",
                        style: const TextStyle(
                          fontSize: 22,
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Wishlist Button (Circle)
                StreamBuilder<bool>(
                  stream: isInWishlistStream(),
                  builder: (context, snapshot) {
                    final isInWishlist = snapshot.data ?? false;
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        iconSize: 28,
                        icon: Icon(
                          isInWishlist ? Icons.favorite : Icons.favorite_border,
                          color: isInWishlist ? Colors.red : Colors.grey,
                        ),
                        onPressed: toggleWishlist,
                      ),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),

            const Text(
              "Description",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              widget.product["description"] ?? "No description available.",
              strutStyle: const StrutStyle(height: 1.5),
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Color.fromARGB(255, 0, 0, 0),
              ),
            ),

            const SizedBox(height: 40),

            // 🔹 ADD TO CART BUTTON
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: () => addToCart(context),
                icon: const Icon(Icons.shopping_cart),
                label: const Text(
                  "Add to Cart",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
