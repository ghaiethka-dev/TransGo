import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../trips/tripsScreen.dart';
import 'my booking.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({Key? key}) : super(key: key);

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;
  String? filterType;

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
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.filter_list,
              color: Colors.white,
            ),
            onSelected: (value) {
              setState(() {
                filterType = value == "All" ? null : value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: "All", child: Text("All")),
              const PopupMenuItem(value: "Trip now", child: Text("Scheduled Trips")),
              const PopupMenuItem(value: "Create", child: Text("Create")),
              const PopupMenuItem(value: "Edit", child: Text("Edit")),
              const PopupMenuItem(value: "Delete", child: Text("Canceled")),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getFilteredStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                      child: Text('Error loading notifications'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: Lottie.asset('images/Loadingg.json'));
                }

                final notifications = snapshot.data!.docs;

                if (notifications.isEmpty) {
                  return const Center(child: Text('No notifications yet'));
                }

                return ListView.builder(
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final notification = notifications[index];
                    final title = notification['title'] ?? '';
                    final message = notification['message'] ?? '';
                    final seen = notification['seen'] ?? false;
                    final includeAction =
                        notification['includeAction'] ?? false;
                    final typeNotif = notification['typenotif'] ?? '';
                    return Card(
                      color: seen ? null : Colors.grey[200],
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: Icon(
                          Icons.notifications,
                          color: seen ? Colors.grey : Colors.blue,
                        ),
                        title: Text(
                          title,
                          style: TextStyle(
                            fontWeight:
                            seen ? FontWeight.normal : FontWeight.bold,
                          ),
                        ),
                        trailing: typeNotif == "Create"
                            ? Icon(Icons.event_available_outlined,size: 30,)
                            : typeNotif == "Edite"
                            ? Icon(Icons.edit_calendar_outlined,size: 30,)
                            : typeNotif == "Delete"
                            ? Icon(Icons.delete_forever_outlined,size: 30,)
                            : typeNotif == "Trip now"
                            ? Icon(Icons.bus_alert_outlined,size: 30,)
                            : null,
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(message),
                            if (includeAction)
                              if (typeNotif == "Create")
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                    ),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              AvailableTripsScreen(),
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'Book Now',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ),
                            if (typeNotif == "Edit")
                              Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Row(
                                  children: [
                                    ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red.shade900,
                                        ),
                                        onPressed: () {
                                          showDialog(
                                              context: context,
                                              barrierDismissible: true,
                                              builder: (contextt) {
                                                return SimpleDialog(children: [
                                                  Center(
                                                      child: Lottie.asset(
                                                          'images/warning.json',
                                                          width: 100)),
                                                  const Center(
                                                    child: Padding(
                                                      padding:
                                                      EdgeInsets.all(10.0),
                                                      child: Text(
                                                        "Please Cancel your book ",
                                                        style: TextStyle(
                                                            fontSize: 16,
                                                            fontWeight:
                                                            FontWeight
                                                                .bold),
                                                      ),
                                                    ),
                                                  )
                                                ]);
                                              });
                                          Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                  builder: (contextt) =>
                                                  const MyBooking()));
                                        },
                                        child: const Text(
                                          "Canceled my book",
                                          style: TextStyle(color: Colors.white),
                                        )),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                AvailableTripsScreen(),
                                          ),
                                        );
                                      },
                                      child: const Text('Book Now'),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        onTap: () {
                          FirebaseFirestore.instance
                              .collection('notifications')
                              .doc(notification.id)
                              .update({'seen': true});
                        },
                        onLongPress: () {
                          _showDeleteDialog(notification.id);
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // الأزرار في الأسفل
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigoAccent),
                    onPressed: _markAllAsSeen,
                    child: const Text('Seen All',
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent),
                    onPressed: _deleteAllNotifications,
                    child: const Text('Delete All',
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Stream<QuerySnapshot> _getFilteredStream() {
    var query = FirebaseFirestore.instance
        .collection('notifications')
        .where('userID', isEqualTo: currentUserId);

    if (filterType != null) {
      query = query.where('typenotif', isEqualTo: filterType);
    }

    return query.snapshots();
  }

  void _showDeleteDialog(String notificationId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Notification'),
          content:
          const Text('Are you sure you want to delete this notification?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await FirebaseFirestore.instance
                    .collection('notifications')
                    .doc(notificationId)
                    .delete();

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Notification deleted')),
                );
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _markAllAsSeen() async {
    final snapshots = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userID', isEqualTo: currentUserId)
        .where('seen', isEqualTo: false)
        .get();

    for (var doc in snapshots.docs) {
      await doc.reference.update({'seen': true});
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All notifications marked as seen')),
    );
  }

  Future<void> _deleteAllNotifications() async {
    final snapshots = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userID', isEqualTo: currentUserId)
        .get();

    for (var doc in snapshots.docs) {
      await doc.reference.delete();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All notifications deleted')),
    );
  }
}
