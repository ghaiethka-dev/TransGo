import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter/services.dart';

class TripDetailsScreen extends StatefulWidget {
  final QueryDocumentSnapshot trip;

  const TripDetailsScreen({Key? key, required this.trip}) : super(key: key);

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;
  final _formKey = GlobalKey<FormState>();

  List<int> _selectedSeats = [];
  List<int> _bookedSeats = [];
  String? paymentMethod;
  TextEditingController _weightController = TextEditingController();
  bool hasCargo = false;
  int totalPrice = 0;

  String? selectedPickup;
  String? selectedDropOff;

  final Map<String, List<String>> pickupLocations = {
    'aleppo': ['garage', 'collage city'],
    'damascus': ['garage harsta', 'garage jaramana'],
    'homs': ['garage', 'collage city', 'alzahraa'],
    'lattakia': ['new garage  ', 'collage city', 'Pullman garage'],
    'tartous': ['new garage ', 'raes bridge'],
    'swieda': ['north garage', 'shahba'],
  };

  final Map<String, List<String>> dropOffLocations = {
    'aleppo': ['garage', 'collage city'],
    'damascus': ['garage harsta', 'garage jaramana'],
    'homs': ['garage', 'collage city', 'alzahraa'],
    'lattakia': ['new garage  ', 'collage city', 'Pullman garage'],
    'tartous': [' new garage ', 'raes bridge'],
    'swieda': ['north garage', 'shahba'],
  };

  @override
  void initState() {
    super.initState();
    _fetchBookedSeats();
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateTotalPrice());
  }

  Future<void> _fetchBookedSeats() async {
    final tripId = widget.trip.id;
    final snapshot = await FirebaseFirestore.instance
        .collection('booking')
        .where('tripId', isEqualTo: tripId)
        .get();

    List<int> booked = [];
    for (var doc in snapshot.docs) {
      if (doc.data().containsKey('seats')) {
        List<dynamic> seatsList = doc['seats'];
        booked.addAll(seatsList.cast<int>());
      }
    }

    setState(() {
      _bookedSeats = booked;
    });
  }

  void _updateTotalPrice() {
    final int seatPrice = widget.trip['price'];
    final int numSeats = _selectedSeats.length;
    int calculatedTotal = seatPrice * numSeats;

    if (hasCargo && _weightController.text.isNotEmpty) {
      final double weight = double.tryParse(_weightController.text) ?? 0.0;
      if (weight > 20) {
        calculatedTotal += 20000;
      }
    }

    setState(() {
      totalPrice = calculatedTotal;
    });
  }

  void _selectPayment(String method) {
    setState(() {
      paymentMethod = method;
    });
  }

  void _toggleSeat(int seatNumber) {
    if (_bookedSeats.contains(seatNumber)) return;

    setState(() {
      _selectedSeats.contains(seatNumber)
          ? _selectedSeats.remove(seatNumber)
          : _selectedSeats.add(seatNumber);
      _updateTotalPrice();
    });
  }

  Future<void> _bookSeats() async {
    final tripId = widget.trip.id;
    final snapshot = await FirebaseFirestore.instance
        .collection('booking')
        .where('tripId', isEqualTo: tripId)
        .get();

    List<int> alreadyBooked = [];
    for (var doc in snapshot.docs) {
      if (doc.data().containsKey('seats')) {
        List<dynamic> seatsList = doc['seats'];
        alreadyBooked.addAll(seatsList.cast<int>());
      }
    }

    bool conflict = _selectedSeats.any((seat) => alreadyBooked.contains(seat));
    if (conflict) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Some selected seats are already booked.')),
      );
      _fetchBookedSeats();
      return;
    }

    if (paymentMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a payment method')),
      );
      return;
    }

    if (selectedPickup == null || selectedDropOff == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please choose pick-up and drop-off locations.')),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login first')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (contextt) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirm Booking',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to confirm the booking?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contextt).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final shippingWeight = _weightController.text;

              final bookingData = {
                'tripId': tripId,
                'seats': _selectedSeats,
                'bookedAt': FieldValue.serverTimestamp(),
                'userId': user.uid,
                'userEmail': user.email,
                'shippingWeight': hasCargo ? shippingWeight : null,
                'states': paymentMethod == 'cash' ? 'temporary' : 'confirmed',
                'paymentMethod': paymentMethod,
                'Price': totalPrice,
                'pickupLocation': selectedPickup,
                'dropoffLocation': selectedDropOff,
              };

              await FirebaseFirestore.instance
                  .collection('booking')
                  .add(bookingData);

              int revenue = totalPrice;

              await FirebaseFirestore.instance
                  .collection("payments")
                  .doc("global")
                  .collection("trips")
                  .doc(tripId)
                  .set({
                "revenue": FieldValue.increment(revenue),
              }, SetOptions(merge: true));

              Navigator.of(contextt).pop(contextt);

              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Lottie.asset('images/Success.json',
                          width: 120, height: 120, repeat: false),
                      const SizedBox(height: 16),
                      const Text('Seats booked successfully!',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );

              setState(() {
                _selectedSeats.clear();
                _weightController.clear();
                selectedPickup = null;
                selectedDropOff = null;
              });

              _fetchBookedSeats();
              _updateTotalPrice();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildSeatBox(int seatNumber) {
    final isBooked = _bookedSeats.contains(seatNumber);
    final isSelected = _selectedSeats.contains(seatNumber);

    return GestureDetector(
      onTap: () => _toggleSeat(seatNumber),
      child: Container(
        width: 45,
        height: 45,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isBooked
              ? Colors.grey
              : isSelected
              ? Colors.indigoAccent.shade700
              : Colors.green,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text('$seatNumber',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildPaymentOption(String title, dynamic icon, String value) {
    final isSelected = paymentMethod == value;

    return GestureDetector(
      onTap: () => _selectPayment(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue[50] : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            if (icon is String)
              Image.asset(icon, width: 40, height: 40)
            else if (icon is IconData)
              Icon(icon, size: 40, color: Colors.grey)
            ,const SizedBox(width: 16),
            Text(title,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.blue : Colors.black)),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOptions() {
    return Column(
      children: [
        _buildPaymentOption('Syriatel Cash', 'images/Syriatel.png', 'syriatel'),
        _buildPaymentOption('MTN Cash', 'images/MTN.png', 'mtn'),
        _buildPaymentOption('Pay at the station', Icons.store, 'cash'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final String fromCity = widget.trip['from'].toString().toLowerCase();
    final String toCity = widget.trip['to'].toString().toLowerCase();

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
          backgroundColor: Colors.transparent,title: const Text('Trip Details',style: TextStyle(color: Colors.white),)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 20,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.location_on_outlined),
                            const SizedBox(width: 8),
                            Text('From: ${widget.trip['from']}')
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            const Icon(Icons.location_on_rounded),
                            const SizedBox(width: 8),
                            Text('To: ${widget.trip['to']}')
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            const Icon(Icons.date_range),
                            const SizedBox(width: 8),
                            Text('Date: ${widget.trip['date']}')
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            const Icon(Icons.access_time),
                            const SizedBox(width: 8),
                            Text('Time: ${widget.trip['time']}')
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            const Icon(Icons.attach_money),
                            const SizedBox(width: 8),
                            Text('Total Price: $totalPrice SYP',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))
                          ]),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Lottie.asset('images/buss.json', width: 80),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Select your seats:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            const SizedBox(height: 16),

            // Seats (1–40)
            Column(
              children: List.generate(10, (rowIndex) {
                final leftSeat1 = rowIndex * 4 + 1;
                final leftSeat2 = rowIndex * 4 + 2;
                final rightSeat1 = rowIndex * 4 + 3;
                final rightSeat2 = rowIndex * 4 + 4;

                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildSeatBox(leftSeat1),
                    _buildSeatBox(leftSeat2),
                    const SizedBox(width: 30),
                    _buildSeatBox(rightSeat1),
                    _buildSeatBox(rightSeat2),
                  ],
                );
              }),
            ),

            // Seats (41–45) last row
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildSeatBox(41),
                _buildSeatBox(42),
                _buildSeatBox(43),
                _buildSeatBox(44),
                _buildSeatBox(45),
              ],
            ),

            const SizedBox(height: 24),
            const Divider(thickness: 2),
            const SizedBox(height: 12),
            const Text('Please choose a payment method',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _buildPaymentOptions(),

            const SizedBox(height: 24),
            const Divider(thickness: 2),
            const SizedBox(height: 12),
            const Text('Choose Pick-up Location:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              isExpanded: true,
              hint: const Text('Select Pick-up'),
              value: selectedPickup,
              items: (pickupLocations[fromCity] ?? [])
                  .map((location) => DropdownMenuItem(
                value: location,
                child: Row(
                  children: [
                    Icon(Icons.place, color: Colors.red),
                    Text(" - $location"),
                  ],
                ),
              ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  selectedPickup = value;
                });
              },
            ),

            const SizedBox(height: 24),
            const Divider(thickness: 2),
            const SizedBox(height: 12),
            const Text('Choose Drop-off Location:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              isExpanded: true,
              hint: const Text('Select Drop-off'),
              value: selectedDropOff,
              items: (dropOffLocations[toCity] ?? [])
                  .map((location) => DropdownMenuItem(
                value: location,
                child: Row(
                  children: [
                    Icon(Icons.place, color: Colors.red),
                    Text(" - $location"),
                  ],
                ),
              ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  selectedDropOff = value;
                });
              },
            ),

            const SizedBox(height: 24),
            const Divider(thickness: 2),
            const SizedBox(height: 12),
            CheckboxListTile(
              title: const Text('Do you have cargo ?'),
              value: hasCargo,
              onChanged: (value) {
                setState(() {
                  hasCargo = value ?? false;
                  if (!hasCargo) _weightController.clear();
                  _updateTotalPrice();
                });
              },
            ),
            if (hasCargo)
              Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction, // ✅ التحقق مباشر
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: TextFormField(
                    controller: _weightController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Shipping weight in kg',
                      border: OutlineInputBorder(),
                      helperText: 'If weight > 20 kg, extra 20,000 SYP is added',
                    ),
                    // ✅ يمنع إدخال أي رمز غير رقم
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a weight';
                      }
                      final double? weight = double.tryParse(value);
                      if (weight == null) {
                        return 'Please enter a valid number';
                      }
                      if (weight <= 0) {
                        return 'Weight must be greater than 0';
                      }
                      if (weight >= 40) {
                        return 'Weight must be less than 40 kg';
                      }
                      return null; // ✅ صالح
                    },
                    onChanged: (_) {
                      _formKey.currentState?.validate(); // ✅ يحدث التحقق أثناء الكتابة
                      _updateTotalPrice();
                    },
                  ),
                ),
              ),

            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.indigoAccent),
              onPressed: () {
                if (_selectedSeats.isNotEmpty) {
                  _bookSeats();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please choose at least one seat.')),
                  );
                }
              },
              child:
              Center(child: Text('Book ${_selectedSeats.length} Seat(s)',style: TextStyle(color: Colors.white),)),
            ),
          ],
        ),
      ),
    );
  }
}
