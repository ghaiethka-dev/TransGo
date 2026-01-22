import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class TripsHistory extends StatelessWidget {
  const TripsHistory({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Trips History'),
          backgroundColor: Color(0xFF6a11cb),
        ),
        body: Center(child: Text("User not logged in")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Expired Trips History',style: TextStyle(color: Colors.white),),
        flexibleSpace: Container(
          // Use a Container with a BoxDecoration to create the gradient
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.indigo, // Starting color (deep indigo)
                Colors.black87, // Ending color (black)
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('booking')
            .where('userId', isEqualTo: currentUserId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text('No trips found.'));
          }

          final bookings = snapshot.data!.docs;

          return FutureBuilder<List<Map<String, dynamic>>>(
            future: _getExpiredBookings(bookings),
            builder: (context, futureSnapshot) {
              if (futureSnapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }

              if (!futureSnapshot.hasData || futureSnapshot.data!.isEmpty) {
                return Center(child: Text('No expired trips found.'));
              }

              final expiredBookings = futureSnapshot.data!;

              return ListView.builder(
                itemCount: expiredBookings.length,
                itemBuilder: (context, index) {
                  final data = expiredBookings[index];

                  final price = data['Price'] ?? '0';
                  final paymentMethod = data['paymentMethod'] ?? 'Unknown';
                  final seats = (data['seats'] as List<dynamic>?)
                      ?.map((s) => s.toString())
                      .join(', ') ??
                      'N/A';
                  final weight = data['shippingWeight']?.toString() ?? 'N/A';

                  final bookedAt = data['bookedAt'] != null
                      ? (data['bookedAt'] as Timestamp).toDate()
                      : null;

                  final formattedDate = bookedAt != null
                      ? DateFormat('yyyy-MM-dd – HH:mm').format(bookedAt)
                      : 'Unknown';

                  final tripData =
                      data['tripData'] as Map<String, dynamic>? ?? {};
                  final tripfrom = tripData['from'] ?? 'No data from';
                  final tripto = tripData['to'] ?? 'No data to';
                  final tripDate = tripData['date'] ?? 'No date';
                  final tripTime = tripData['time'] ?? 'No time';

                  return Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Card(
                      
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Trip : $tripfrom –--> $tripto',
                                  style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Trip Date & Time: $tripDate – $tripTime',
                                  style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Text('Seats: $seats'),
                                Text('Price: $price SYP'),
                                Text('Shipping Weight: $weight kg'),
                                Text('Payment: $paymentMethod'),
                                Text('Booked At: $formattedDate'),
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: ElevatedButton.icon(
                                    onPressed: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: Text('Confirm Deletion'),
                                          content: Text(
                                              'Are you sure you want to delete this booking?'),
                                          actions: [
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(context, false),
                                                child: Text('Cancel')),
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(context, true),
                                                child: Text('Delete')),
                                          ],
                                        ),
                                      );
                            
                                      if (confirm == true) {
                                        await FirebaseFirestore.instance
                                            .collection('booking')
                                            .doc(data['bookingId'])
                                            .delete();
                                      }
                                    },
                                    icon: Icon(Icons.delete),
                                    label: Text('Delete'),
                                    style: ElevatedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      backgroundColor: Colors.red,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                )
                              ],
                            ),
                            Image.asset('images/expired.png',width: 70,)
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _getExpiredBookings(
      List<QueryDocumentSnapshot> bookings) async {
    List<Map<String, dynamic>> expiredBookings = [];

    for (var doc in bookings) {
      final data = doc.data() as Map<String, dynamic>;
      final tripID = data['tripId'] ?? '';

      if (tripID.isEmpty) continue;

      final tripSnapshot = await FirebaseFirestore.instance
          .collection('trips')
          .doc(tripID)
          .get();

      if (tripSnapshot.exists) {
        final tripData = tripSnapshot.data() as Map<String, dynamic>;
        if (tripData['status'] == 'expired') {
          data['tripData'] = tripData;
          data['bookingId'] = doc.id;
          expiredBookings.add(data);
        }
      }
    }

    return expiredBookings;
  }
}
