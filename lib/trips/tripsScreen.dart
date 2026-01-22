import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shimmer/shimmer.dart';
import '../classes/tripCard.dart';

class AvailableTripsScreen extends StatefulWidget {
  @override
  State<AvailableTripsScreen> createState() => _AvailableTripsScreenState();
}

class _AvailableTripsScreenState extends State<AvailableTripsScreen> {
  String? selectedFromCity;
  String? selectedToCity;

  final List<String> cities = [
    "Swieda",
    "Damascus",
    "Lattakia",
    "Homs",
    "Tartous",
    "Aleppo"
  ];

  @override
  Widget build(BuildContext context) {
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
        backgroundColor: Colors.transparent,
        title: Text(
          'Available Trips' +
              (selectedFromCity != null ? ' | From: $selectedFromCity' : '') +
              (selectedToCity != null ? ' | To: $selectedToCity' : ''),
          style: TextStyle(fontSize: 18,color: Colors.white),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.filter_alt,color: Colors.white,),
            onSelected: (value) {
              if (value.startsWith("from:")) {
                setState(() {
                  selectedFromCity = value.substring(5);
                });
              } else if (value.startsWith("to:")) {
                setState(() {
                  selectedToCity = value.substring(3);
                });
              } else if (value == "clearFrom") {
                setState(() {
                  selectedFromCity = null;
                });
              } else if (value == "clearTo") {
                setState(() {
                  selectedToCity = null;
                });
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(child: Text("Filter by From"), enabled: false),
              ...cities.map(
                    (city) => PopupMenuItem(
                  value: "from:$city",
                  child: Text(city),
                ),
              ),
              PopupMenuItem(
                value: "clearFrom",
                child: Text("Clear From filter"),
              ),
              PopupMenuDivider(),
              PopupMenuItem(child: Text("Filter by To"), enabled: false),
              ...cities.map(
                    (city) => PopupMenuItem(
                  value: "to:$city",
                  child: Text(city),
                ),
              ),
              PopupMenuItem(
                value: "clearTo",
                child: Text("Clear To filter"),
              ),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _buildQuery().snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView.builder(
              itemCount: 3,
              itemBuilder: (context, index) => Shimmer.fromColors(
                baseColor: Colors.grey[300]!,
                highlightColor: Colors.grey[100]!,
                child: Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text('No trips found.'));
          }

          final trips = snapshot.data!.docs;

          return FutureBuilder<List<QueryDocumentSnapshot>>(
            future: _handleTrips(trips),
            builder: (context, futureSnapshot) {
              if (!futureSnapshot.hasData) {
                return Center(
                    child: Lottie.asset('images/Loadingg.json', width: 200));
              }
              final availableTrips = futureSnapshot.data!;
              if (availableTrips.isEmpty) {
                return Center(child: Text('No available trips at the moment.'));
              }

              return ListView.builder(
                itemCount: availableTrips.length,
                itemBuilder: (context, index) {
                  if (availableTrips[index]["status"] == 'expired') {
                    return Center(
                        child: Text('No available trips at the moment.'));
                  }

                  return TripCard(trip: availableTrips[index]);
                },
              );
            },
          );
        },
      ),
    );
  }

  /// بناء الاستعلام حسب الفلاتر
  Query _buildQuery() {
    Query query = FirebaseFirestore.instance.collection('trips');

    if (selectedFromCity != null) {
      query = query.where('from', isEqualTo: selectedFromCity);
    }
    if (selectedToCity != null) {
      query = query.where('to', isEqualTo: selectedToCity);
    }
    query = query.where('status', isEqualTo: 'available');
    return query;
  }

  Future<List<QueryDocumentSnapshot>> _handleTrips(
      List<QueryDocumentSnapshot> trips) async {
    await _deletePastTrips(trips);
    final refreshedSnapshot = await _buildQuery().get();
    final refreshedTrips = refreshedSnapshot.docs;
    return await _filterAvailableTrips(refreshedTrips);
  }

  Future<void> _deletePastTrips(List<QueryDocumentSnapshot> trips) async {
    final now = DateTime.now();

    for (var trip in trips) {
      try {
        final dateStr = trip['date'];
        String timeStr = trip['time'];

        final dateParts = dateStr.split('-');

        int hour;
        int minute;

        if (timeStr.toUpperCase().contains('AM') ||
            timeStr.toUpperCase().contains('PM')) {
          final isPM = timeStr.toUpperCase().contains('PM');
          timeStr = timeStr
              .replaceAll(RegExp(r'AM|PM', caseSensitive: false), '')
              .trim();

          final timeParts = timeStr.split(':');
          hour = int.parse(timeParts[0]);
          minute = int.parse(timeParts[1]);

          if (isPM && hour != 12) {
            hour += 12;
          } else if (!isPM && hour == 12) {
            hour = 0;
          }
        } else {
          final timeParts = timeStr.split(':');
          hour = int.parse(timeParts[0]);
          minute = int.parse(timeParts[1]);
        }

        if (dateParts.length == 3) {
          final tripDateTime = DateTime(
            int.parse(dateParts[0]),
            int.parse(dateParts[1]),
            int.parse(dateParts[2]),
            hour,
            minute,
          );
          if (tripDateTime.isBefore(now)) {
            final bookingsSnapshot = await FirebaseFirestore.instance
                .collection('booking')
                .where('tripId', isEqualTo: trip.id)
                .get();

            for (var booking in bookingsSnapshot.docs) {
              final userId = booking['userId'];

              await FirebaseFirestore.instance.collection('notifications').add({
                'userID': userId,
                'title': 'your scheduled trip',
                'message':
              'It is now time for your scheduled trip on $dateStr at ${trip['time']}',
                'timestamp': FieldValue.serverTimestamp(),
                'seen': false,
                'includeAction': true,
                'typenotif': 'Trip now',
              });
            }

            await FirebaseFirestore.instance
                .collection('trips')
                .doc(trip.id)
                .update({
              'status': 'expired',
            });

            print('🗑 تم حذف الرحلة المنتهية: ${trip.id}');
          }
        }
      } catch (e) {
        print('⚠️ خطأ أثناء تحليل تاريخ الرحلة: ${trip.id} - $e');
      }
    }
  }

  Future<List<QueryDocumentSnapshot>> _filterAvailableTrips(
      List<QueryDocumentSnapshot> trips) async {
    List<QueryDocumentSnapshot> availableTrips = [];

    for (var trip in trips) {
      final tripId = trip.id;

      final bookingsSnapshot = await FirebaseFirestore.instance
          .collection('booking')
          .where('tripId', isEqualTo: tripId)
          .get();

      int bookedSeats = 0;
      for (var booking in bookingsSnapshot.docs) {
        if (booking.data().containsKey('seats')) {
          bookedSeats += (booking['seats'] as List).length;
        }
      }

      if (bookedSeats < 45) {
        availableTrips.add(trip);
      }
    }

    return availableTrips;
  }
}
