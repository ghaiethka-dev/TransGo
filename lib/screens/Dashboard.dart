import 'package:animated_card/animated_card.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:page_transition/page_transition.dart';
import 'package:transportation/trips/tripHistory.dart';
import 'package:transportation/trips/tripsScreen.dart';
import 'Notifications.dart';
import 'Profile.dart';
import 'Support.dart';
import 'my booking.dart';

class UserDashboardScreen extends StatefulWidget {
  const UserDashboardScreen({Key? key}) : super(key: key);

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  int _selectedIndex = 0;
  int _unreadNotificationsCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchUnreadNotifications();

  }

  void _fetchUnreadNotifications() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) return;

    FirebaseFirestore.instance
        .collection('notifications')
        .where('userID', isEqualTo: currentUserId)
        .where('seen', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
      setState(() {
        _unreadNotificationsCount = snapshot.docs.length;
      });
    });
  }

  // Define grid items
  final List<_GridItem> _items = [
    _GridItem(
        label: 'Available Trips',
        icon: Icons.directions_bus,
        page: AvailableTripsScreen()),
    _GridItem(
        label: 'Trip History', icon: Icons.history, page: const TripsHistory()),
    _GridItem(
        label: 'Notifications',
        icon: Icons.notifications,
        page: const NotificationsPage()),
    _GridItem(
        label: 'Support', icon: Icons.support_agent, page: const SupportPage()),
  ];

  // Bottom nav pages
  static List<Widget> _bottomNavPages = [
    const UserDashboardScreen(),
    const MyBooking(),
    const ProfileScreen(),
  ];

  void _onBottomNavTap(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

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
        title: AnimatedTextKit(
          animatedTexts: [
            ColorizeAnimatedText(
              'TransGo',
              textStyle: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
              colors: [
                Colors.white,
                Colors.yellow.shade300,
                Colors.yellow.shade500,
                Colors.yellow.shade600,
              ],
              speed: const Duration(milliseconds: 300),
            ),
          ],
          isRepeatingAnimation: true,
          repeatForever: true,
          pause: const Duration(milliseconds: 0), // بدون توقف بين الدورات
        ),
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
      ),
      body: _selectedIndex == 0
          ? Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [

            Lottie.asset(
              'images/busdash.json',
              height: 150,
            ),
            const SizedBox(height: 12),
            // الشبكة
            Expanded(
              child: GridView.builder(
                itemCount: _items.length,
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        PageTransition(
                          type: PageTransitionType.leftToRight,
                          child: item.page,
                          childCurrent: const UserDashboardScreen(),
                        ),
                      );
                    },
                    child: AnimatedCard(
                      direction: AnimatedCardDirection.top,

                      child: Container(
                        width: 300,
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(12),
                          gradient:  LinearGradient(
                              colors: [
                                Colors.indigoAccent,// Starting color (deep indigo)
                                Colors.indigo,// Starting color (deep indigo)
                                Colors.black87, // Ending color (black)
                              ],
                              begin: Alignment.topLeft,

                              end: Alignment.bottomRight
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            item.label == 'Notifications'
                                ? Stack(
                              children: [
                                Icon(item.icon,
                                    size: 40, color: Colors.white),
                                if (_unreadNotificationsCount > 0)
                                  Positioned(
                                    right: 0,
                                    top: 0,
                                    child: Container(
                                      padding:
                                      const EdgeInsets.all(5),
                                      decoration:
                                      const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '$_unreadNotificationsCount',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12),
                                      ),
                                    ),
                                  ),
                              ],
                            )
                                : Icon(item.icon,
                                size: 40, color: Colors.white),
                            const SizedBox(height: 8),
                            Text(
                              item.label,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      )
          : Center(child: _bottomNavPages[_selectedIndex]),
      bottomNavigationBar: CurvedNavigationBar(

        index: _selectedIndex,

        backgroundColor: Colors.white,

        color: Colors.indigo.shade600,

        buttonBackgroundColor: Colors.indigo.shade700,
        animationDuration: const Duration(milliseconds: 300),
        items: const <Widget>[
          Icon(
            Icons.home,
            size: 30,
            color: Colors.white,
          ),
          Icon(Icons.book_online_outlined, size: 30, color: Colors.white),
          Icon(Icons.person, size: 30, color: Colors.white),
        ],
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
          _onBottomNavTap(index);
        },
      ),
    );
  }
}

class _GridItem {
  final String label;
  final IconData icon;
  final Widget page;

  _GridItem({required this.label, required this.icon, required this.page});
}
