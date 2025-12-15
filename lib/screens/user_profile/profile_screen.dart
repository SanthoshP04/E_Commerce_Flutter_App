import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_2/screens/auth/signin_screen.dart';
import 'edit_profile_screen.dart';
import '../orders/order_details_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const SigninScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text("Please Login")));
    }

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      appBar: AppBar(
        title: const Text("My Profile"),
        backgroundColor: const Color.fromARGB(255, 255, 255, 255),
        foregroundColor: const Color.fromARGB(255, 0, 0, 0),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildUserProfile(context, user.uid),
            const SizedBox(height: 25),
            const Text(
              "Order History",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _buildOrderHistory(user.uid),
          ],
        ),
      ),
    );
  }

  // ---------------- USER PROFILE ----------------

  Widget _buildUserProfile(BuildContext context, String uid) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        String name = "User";
        String email = FirebaseAuth.instance.currentUser?.email ?? "";
        String phone = "Not set";
        String role = "user";
        String? profileImage;
        Map<String, dynamic> userData = {};

        if (snapshot.hasData && snapshot.data!.exists) {
          userData = snapshot.data!.data() as Map<String, dynamic>;
          name = userData['username'] ?? "User";
          email = userData['email'] ?? email;
          phone = userData['phone'] ?? "Not set";
          role = userData['role'] ?? "user";
          profileImage = userData['profileImage'];
        }

        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color.fromARGB(255, 2, 2, 2), width: 2),
                      ),
                      child: ClipOval(
                        child: (profileImage != null && profileImage.isNotEmpty)
                            ? Image.network(profileImage, fit: BoxFit.cover)
                            : Center(
                                child: Text(
                                  name[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.bold,
                                    color: Color.fromARGB(255, 0, 0, 0),
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(email),
                          Text(phone, style: const TextStyle(fontSize: 12)),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: role == "admin"
                                  ? Colors.red[100]
                                  : Colors.blue[100],
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              role.toUpperCase(),
                              style: TextStyle(
                                color: role == "admin"
                                    ? Colors.red
                                    : Colors.blue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit),
                    label: const Text("Edit Profile"),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditProfileScreen(userData: userData),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------- ORDER HISTORY ----------------

  Widget _buildOrderHistory(String uid) {
    final ScrollController _scrollController = ScrollController();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _emptyOrders();
        }

        final orders = snapshot.data!.docs;

        return SizedBox(
          height: 300,
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: true,
            child: ListView.builder(
              controller: _scrollController,
              itemCount: orders.length,
              itemBuilder: (context, index) {
                var order = orders[index];
                var data = order.data() as Map<String, dynamic>;

                List items = data['items'] ?? [];
                String status = data['status'] ?? "Pending";
                Timestamp? time = data['orderDate'];

                // Get first product image
                String imageUrl = "";
                if (items.isNotEmpty && items[0]['image'] != null) {
                  imageUrl = items[0]['image'];
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderDetailsScreen(
                            orderId: order.id,
                            orderData: data,
                          ),
                        ),
                      );
                    },

                    // PRODUCT IMAGE
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              width: 55,
                              height: 55,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 55,
                              height: 55,
                              color: Colors.grey[300],
                              child: const Icon(Icons.image_not_supported),
                            ),
                    ),

                    // ORDER TEXT
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Order #${order.id.substring(0, 6)}",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getOrderName(data),
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),

                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Total: ₹${data['totalAmount']}"),
                        if (time != null)
                          Text(
                            time.toDate().toString().split(" ")[0],
                            style: const TextStyle(fontSize: 12),
                          ),
                      ],
                    ),

                    trailing: Text(
                      status,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: status == "Approved"
                            ? Colors.green
                            : status == "Declined"
                            ? Colors.red
                            : Colors.deepOrange,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ---------------- ORDER NAME FUNCTION ----------------

  String _getOrderName(Map<String, dynamic> data) {
    if (data['items'] == null || data['items'].isEmpty) {
      return "No Items";
    }

    List items = data['items'];

    String firstName = items[0]['name'] ?? "Product";

    if (items.length > 1) {
      return "$firstName and more…";
    }

    return firstName;
  }

  // ---------------- EMPTY ORDERS ----------------

  Widget _emptyOrders() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        children: [
          Icon(Icons.shopping_bag_outlined, size: 50),
          SizedBox(height: 10),
          Text("No orders found"),
        ],
      ),
    );
  }
}
