import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';

class MyBooking extends StatelessWidget {
  const MyBooking({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) {
      return Scaffold(
        appBar: AppBar(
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
          title: Text('My Bookings'),
          backgroundColor: Colors.transparent,
        ),
        body: Center(child: Text("User not logged in")),
      );
    }

    return Scaffold(
      appBar: AppBar(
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
        title: Text('My Bookings',style: TextStyle(color: Colors.white,fontWeight: FontWeight.bold),),
        centerTitle: true,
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
            return Center(child: Text('No bookings found.'));
          }

          final bookings = snapshot.data!.docs;

          return ListView.builder(
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final doc = bookings[index];
              final data = doc.data() as Map<String, dynamic>;

              final price = data['Price'] ?? '0';
              final paymentMethod = data['paymentMethod'] ?? 'Unknown';
              final seats = (data['seats'] as List<dynamic>?)
                  ?.map((s) => s.toString())
                  .join(', ') ??
                  'N/A';
              final weight = data['shippingWeight']?.toString() ?? 'N/A';
              final tripID = data['tripId'] ?? 'N/A';
              final bookingState = data['states'] ?? '';

              final bookedAt = data['bookedAt'] != null
                  ? (data['bookedAt'] as Timestamp).toDate()
                  : null;

              final formattedDate = bookedAt != null
                  ? DateFormat('yyyy-MM-dd – HH:mm').format(bookedAt)
                  : 'Unknown';

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('trips')
                    .doc(tripID)
                    .get(),
                builder: (context, tripSnapshot) {
                  if (tripSnapshot.connectionState == ConnectionState.waiting) {
                    return SizedBox();
                  }
                  if (!tripSnapshot.hasData || !tripSnapshot.data!.exists) {
                    return SizedBox();
                  }

                  final tripData =
                      tripSnapshot.data!.data() as Map<String, dynamic>? ?? {};

                  if (tripData['status'] == 'expired') {
                    return SizedBox();
                  }

                  final tripfrom = tripData['from'] ?? 'No data from';
                  final tripto = tripData['to'] ?? 'No data to';
                  final tripDate = tripData['date'] ?? 'No date';
                  final tripTime = tripData['time'] ?? 'No time';

                  // ✅ حالة انتظار الدفع
                  if (paymentMethod == 'cash' && bookingState == 'temporary') {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Card(
                        color: Colors.orange[100],
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                  child: Lottie.asset('images/warning.json',
                                      width: 100)),
                              Text(
                                'Your trip from $tripfrom to $tripto is awaiting payment at the station',
                                style: TextStyle(
                                  color: Colors.orange[900],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Please complete the payment before the 2 Hours end to secure your booking.',
                                style: TextStyle(color: Colors.black87),
                              ),
                              const SizedBox(height: 10),


                              BookingCountdown(
                                bookedAt: bookedAt!,
                                duration: Duration(hours: 2),
                                bookingId: doc.id,
                                tripId: tripID,
                                seats: (data['seats'] as List<dynamic>?)
                                    ?.map((s) => s.toString())
                                    .toList() ?? [],
                                price: double.tryParse(price.toString()) ?? 0, // ✅ تمرير السعر
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  // ✅ العرض العادي إذا مؤكد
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
                        child: Column(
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
                              alignment: Alignment.centerRight,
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
                                        .doc(doc.id)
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
}

// ✅ ويدجت الكاونت داون
class BookingCountdown extends StatefulWidget {
  final DateTime bookedAt;
  final Duration duration;
  final String bookingId;
  final String tripId;
  final double price;
  final List<String> seats;

  const BookingCountdown({
    super.key,
    required this.bookedAt,
    required this.duration,
    required this.bookingId,
    required this.tripId,
    required this.seats,
    required this.price,
  });

  @override
  _BookingCountdownState createState() => _BookingCountdownState();
}

class _BookingCountdownState extends State<BookingCountdown> {
  late Duration remaining;
  Timer? timer;
  bool deleted = false;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    timer = Timer.periodic(Duration(seconds: 1), (_) => _updateRemaining());
  }

  Future<void> _deleteBooking() async {
    if (deleted) return;
    deleted = true;

    // 1- احذف الحجز
    await FirebaseFirestore.instance
        .collection('booking')
        .doc(widget.bookingId)
        .delete();

    // 2- حرر المقاعد من الرحلة
    final tripRef =
    FirebaseFirestore.instance.collection('trips').doc(widget.tripId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(tripRef);
      if (!snapshot.exists) return;

      final tripData = snapshot.data() as Map<String, dynamic>;
      final currentSeats =
          (tripData['seats'] as List<dynamic>?)?.map((s) => s.toString()).toList() ?? [];

      // رجع المقاعد للحجز
      for (var seat in widget.seats) {
        currentSeats.remove(seat);
      }

      transaction.update(tripRef, {'seats': currentSeats});
    });
    await FirebaseFirestore.instance
        .collection("payments")
        .doc("global")
        .collection("trips")
        .doc(widget.tripId)
        .set({
      "revenue": FieldValue.increment(-widget.price), // ✅ نقص السعر
    }, SetOptions(merge: true));
  }

  void _updateRemaining() async {
    final endTime = widget.bookedAt.add(widget.duration);
    final now = DateTime.now();
    setState(() {
      remaining = endTime.isBefore(now) ? Duration.zero : endTime.difference(now);
    });

    if (remaining == Duration.zero) {
      await _deleteBooking();
      timer?.cancel();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (remaining == Duration.zero) {
      return Text(
      "Time over ...",
        style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
      );
    }
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes % 60;
    final seconds = remaining.inSeconds % 60;

    return Text(
      " Time left: ${hours.toString().padLeft(2, '0')}h "
          "${minutes.toString().padLeft(2, '0')}m "
          "${seconds.toString().padLeft(2, '0')}s",
      style: TextStyle(
        color: Colors.orange[900],
        fontWeight: FontWeight.bold,
      ),
    );

  }
}
