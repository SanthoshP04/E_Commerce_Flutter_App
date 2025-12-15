import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class RevenueScreen extends StatelessWidget {
  const RevenueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Revenue & Stats"),
        backgroundColor: const Color.fromARGB(255, 255, 255, 255),
        foregroundColor: const Color.fromARGB(255, 8, 8, 8),
      ),

      // 🔥 FETCH ALL ORDERS — NO FILTER
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy("orderDate")
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final orders = snapshot.data!.docs;

          if (orders.isEmpty) {
            return const Center(
              child: Text(
                "No revenue data yet",
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          double totalRevenue = 0;

          double creditCardAmount = 0;
          double upiAmount = 0;
          double codAmount = 0;

          Map<String, double> revenueByDate = {};

          // 🔥 PROCESS ALL ORDERS
          for (var doc in orders) {
            var data = doc.data() as Map<String, dynamic>;

            double amount = (data['totalAmount'] ?? 0).toDouble();
            Timestamp orderDate = data['orderDate'];
            String payment = (data['paymentMethod'] ?? "")
                .toString()
                .toLowerCase();

            totalRevenue += amount;

            if (payment.contains("credit")) {
              creditCardAmount += amount;
            } else if (payment.contains("upi") ||
                payment.contains("gpay") ||
                payment.contains("google")) {
              upiAmount += amount;
            } else if (payment.contains("cod") || payment.contains("cash")) {
              codAmount += amount;
            }

            DateTime date = orderDate.toDate();
            String dateKey = DateFormat('yyyy-MM-dd').format(date);

            revenueByDate.update(
              dateKey,
              (value) => value + amount,
              ifAbsent: () => amount,
            );
          }

          final sortedEntries = revenueByDate.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key));

          List<FlSpot> graphPoints = [];
          double maxRevenue = 0;

          for (int i = 0; i < sortedEntries.length; i++) {
            double val = sortedEntries[i].value;
            if (val > maxRevenue) maxRevenue = val;

            graphPoints.add(FlSpot(i.toDouble(), val));
          }

          double yAxisMax = maxRevenue * 1.2;
          if (yAxisMax < 100) yAxisMax = 100;

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTotalRevenueCard(totalRevenue),
                  const SizedBox(height: 25),
                  _buildPaymentBreakdown(
                    creditCardAmount,
                    upiAmount,
                    codAmount,
                    totalRevenue,
                  ),
                  const SizedBox(height: 30),

                  const Text(
                    "Revenue Trend",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  _buildRevenueGraph(graphPoints, sortedEntries, yAxisMax),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTotalRevenueCard(double totalRevenue) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple, Colors.purple.shade700],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Text(
            "Total Revenue",
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "₹${NumberFormat('#,##0.00').format(totalRevenue)}",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentBreakdown(
    double card,
    double upi,
    double cod,
    double total,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Payment Method Breakdown",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        _paymentTile("Credit Card", card, Colors.blue),
        _paymentTile("UPI / GPay", upi, Colors.green),
        _paymentTile("Cash on Delivery", cod, Colors.orange),
      ],
    );
  }

  Widget _paymentTile(String name, double amount, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            blurRadius: 5,
            color: Colors.grey.withOpacity(0.1),
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 8, backgroundColor: color),
          const SizedBox(width: 12),
          Text(name, style: const TextStyle(fontSize: 16)),
          const Spacer(),
          Text(
            "₹${NumberFormat('#,##0').format(amount)}",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueGraph(
    List<FlSpot> graphPoints,
    List<MapEntry<String, double>> sortedEntries,
    double yAxisMax,
  ) {
    return Container(
      height: 300,
      padding: const EdgeInsets.only(right: 16, top: 10, bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: yAxisMax / 5,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Colors.grey.shade200, strokeWidth: 1),
          ),

          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  int index = value.toInt();
                  if (index < 0 || index >= sortedEntries.length) {
                    return const SizedBox.shrink();
                  }
                  DateTime date = DateTime.parse(sortedEntries[index].key);
                  return Text(
                    DateFormat('MMM d').format(date),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: yAxisMax / 5,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  if (value == 0) return const SizedBox.shrink();
                  return Text(
                    compactNumber(value),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  );
                },
              ),
            ),
          ),

          borderData: FlBorderData(show: false),

          lineBarsData: [
            LineChartBarData(
              spots: graphPoints,
              isCurved: true,
              color: Colors.purple,
              barWidth: 3,
              isStrokeCapRound: true,
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    Colors.purple.withOpacity(0.3),
                    Colors.purple.withOpacity(0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              dotData: FlDotData(show: true),
            ),
          ],

          minX: 0,
          maxX: (graphPoints.length - 1).toDouble(),
          minY: 0,
          maxY: yAxisMax,
        ),
      ),
    );
  }

  String compactNumber(double number) {
    if (number >= 1000000) return "${(number / 1000000).toStringAsFixed(1)}M";
    if (number >= 1000) return "${(number / 1000).toStringAsFixed(1)}k";
    return number.toStringAsFixed(0);
  }
}
