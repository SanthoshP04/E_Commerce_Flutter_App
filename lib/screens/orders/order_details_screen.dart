import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OrderDetailsScreen extends StatelessWidget {
  final String orderId;
  final Map<String, dynamic> orderData;

  const OrderDetailsScreen({
    super.key,
    required this.orderId,
    required this.orderData,
  });

  @override
  Widget build(BuildContext context) {
    // FIXED: Correct timestamp field
    final Timestamp? timestamp = orderData['orderDate'];
    final String dateStr = timestamp != null
        ? timestamp.toDate().toString().split('.')[0]
        : "Unknown Date";

    final String status = orderData['status'] ?? "Pending";
    final double totalAmount =
        (orderData['totalAmount'] ?? 0).toDouble();

    // FIXED: Safe item list
    final List<dynamic> items =
        (orderData['items'] ?? []) is List ? orderData['items'] : [];

    // FIXED: Correct shipping address structure
    final Map<String, dynamic> shipping =
        orderData['shippingAddress'] ?? {};

    final String address =
        "${shipping['name'] ?? ''}, ${shipping['address'] ?? ''}, ${shipping['city'] ?? ''}, ${shipping['zip'] ?? ''}"
            .trim()
            .replaceAll(RegExp(r',\s*,?'), ',')
            .replaceAll(RegExp(r'^,|,$'), '');

    final String phone = shipping['phone'] ?? "No Phone Provided";

    // Status colors
    Color statusColor = Colors.orange;
    if (status == "Shipped") statusColor = Colors.blue;
    if (status == "Delivered") statusColor = Colors.green;
    if (status == "Cancelled") statusColor = Colors.red;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Order Details"),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildOrderHeader(status, statusColor, dateStr),
            const SizedBox(height: 20),

            const Text(
              "Items Ordered",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index] as Map<String, dynamic>;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: item['image'] != null
                          ? Image.network(
                              item['image'],
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 50,
                              height: 50,
                              color: Colors.orange.shade50,
                              child: const Icon(Icons.image_not_supported),
                            ),
                    ),
                    title: Text(
                      item['name'] ?? "Product",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text("Qty: ${item['quantity'] ?? 1}"),
                    trailing: Text(
                      "₹${item['price']}",
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            const Text(
              "Shipping Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow(Icons.location_on, "Address",
                      address.isNotEmpty ? address : "No Address Provided"),
                  const Divider(),
                  _buildInfoRow(Icons.phone, "Phone", phone),
                  const Divider(),
                  _buildInfoRow(Icons.payment, "Payment Method",
                      orderData['paymentMethod'] ?? "Cash on Delivery"),
                ],
              ),
            ),

            const SizedBox(height: 20),

            _buildTotalAmount(totalAmount),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderHeader(String status, Color statusColor, String dateStr) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Order #${orderId.substring(0, 6).toUpperCase()}",
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            "Placed On: $dateStr",
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.grey),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontSize: 15)),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildTotalAmount(double totalAmount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("Total Amount",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(
            "₹$totalAmount",
            style: const TextStyle(
                color: Colors.deepOrange,
                fontSize: 22,
                fontWeight: FontWeight.bold),
          )
        ],
      ),
    );
  }
}
