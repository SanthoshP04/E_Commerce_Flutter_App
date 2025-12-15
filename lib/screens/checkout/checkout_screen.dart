import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
// 👇 FIXED IMPORT: Uses the full package path
import 'package:flutter_application_2/screens/home/home_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final double totalAmount;

  const CheckoutScreen({super.key, required this.totalAmount});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  // Text Controllers for Address
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _zipController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  String _paymentMethod = "Credit Card";
  bool _isLoading = false;

  // 🔥 PLACE ORDER FUNCTION
  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      // 1. Get Cart Items from Firestore
      final cartSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .get();

      List<Map<String, dynamic>> orderItems = [];

      // 2. Prepare Cart Items for Order
      for (var doc in cartSnapshot.docs) {
        orderItems.add(doc.data());
      }

      // 3. Create Order Data
      Map<String, dynamic> orderData = {
        "userId": user.uid,
        "items": orderItems,
        "totalAmount": widget.totalAmount,
        "shippingAddress": {
          "name": _nameController.text,
          "address": _addressController.text,
          "city": _cityController.text,
          "zip": _zipController.text,
          "phone": _phoneController.text,
        },
        "paymentMethod": _paymentMethod,
        "status": "Pending",
        "orderDate": DateTime.now(),
      };

      // 4. Save to 'orders' collection
      await FirebaseFirestore.instance.collection('orders').add(orderData);

      // 5. CLEAR THE CART (Batch Delete)
      WriteBatch batch = FirebaseFirestore.instance.batch();
      for (var doc in cartSnapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (mounted) {
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Order Failed: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Column(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 60),
            SizedBox(height: 10),
            Text("Order Placed!"),
          ],
        ),
        content: const Text(
          "Your order has been successfully placed. You can view it in the 'Orders' section.",
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                // 👇 FIXED: Removed 'const' to prevent errors
                MaterialPageRoute(builder: (context) => HomeScreen()),
                (route) => false,
              );
            },
            child: const Text("Go to Home"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Checkout"),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 📦 SECTION 1: SHIPPING ADDRESS
              const Text(
                "Shipping Address",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              _buildTextField(_nameController, "Full Name", Icons.person),
              const SizedBox(height: 10),
              _buildTextField(
                _phoneController,
                "Phone Number",
                Icons.phone,
                isNumber: true,
              ),
              const SizedBox(height: 10),
              _buildTextField(_addressController, "Street Address", Icons.home),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      _cityController,
                      "City",
                      Icons.location_city,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildTextField(
                      _zipController,
                      "Zip Code",
                      Icons.map,
                      isNumber: true,
                    ),
                  ),
                ],
              ),

              const Divider(height: 40, thickness: 1),

              // 💳 SECTION 2: PAYMENT METHOD
              const Text(
                "Payment Method",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),

              _buildPaymentOption("Credit Card", Icons.credit_card),
              _buildPaymentOption("UPI / GPay", Icons.qr_code),
              _buildPaymentOption("Cash on Delivery", Icons.money),

              const Divider(height: 40, thickness: 1),

              // 💰 SECTION 3: ORDER SUMMARY
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Total Amount:", style: TextStyle(fontSize: 18)),
                  Text(
                    "₹${widget.totalAmount.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // ✅ SECTION 4: PAY BUTTON
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _placeOrder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "CONFIRM ORDER",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String value, IconData icon) {
    return RadioListTile(
      value: value,
      groupValue: _paymentMethod,
      activeColor: Colors.deepOrange,
      title: Row(
        children: [
          Icon(icon, color: Colors.grey[700]),
          const SizedBox(width: 10),
          Text(value),
        ],
      ),
      onChanged: (newValue) {
        setState(() {
          _paymentMethod = newValue.toString();
        });
      },
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isNumber = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
      validator: (value) {
        if (value == null || value.isEmpty) return "Enter $label";
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.deepOrange),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Colors.grey[100],
      ),
    );
  }
}
