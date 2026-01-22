import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:lottie/lottie.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';

class SupportPage extends StatefulWidget {
  const SupportPage({Key? key}) : super(key: key);

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  final TextEditingController _messageController = TextEditingController();

  Future<void> _sendEmail() async {
    final Email email = Email(
      body: _messageController.text,
      subject: 'Issue or Inquiry from the App',
      recipients: ['support@myapp.com'],
      isHTML: false,
    );

    await FlutterEmailSender.send(email);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Message sent successfully')),
    );
    _messageController.clear();
  }

  Future<void> _launchPhone() async {
    final Uri phoneUri = Uri.parse('tel:+963937834051');
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    }
  }

  Future<void> _launchWhatsApp() async {
    final Uri whatsappUri = Uri.parse('https://wa.me/963937834051');
    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri);
    }
  }

  Future<void> _launchEmail() async {
    final Uri emailUri = Uri.parse('mailto:support@myapp.com');
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Support',style: TextStyle(color: Colors.white),),flexibleSpace: Container(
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
        backgroundColor: Colors.transparent,),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome to the support page. We are here to help you!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),
            Center(child: Lottie.asset('images/Support.json',width: 250)),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.blue),
              title: const Text('Contact us via Email'),
              subtitle: const Text('support@myapp.com'),
              onTap: _launchEmail,
            ),
            ListTile(
              leading: const Icon(Icons.phone, color: Colors.green),
              title: const Text('Call us'),
              subtitle: const Text('+963 900 000 000'),
              onTap: _launchPhone,
            ),
            ListTile(
              leading: const FaIcon(FontAwesomeIcons.whatsapp, color: Colors.green),
              title: const Text('Chat with us on WhatsApp'),
              onTap: _launchWhatsApp,
            ),

            const Divider(height: 40),

            const Text(
              'Send us your feedback or issue:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _messageController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Write your message here...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _sendEmail,
              icon: const Icon(Icons.send),
              label: const Text('Send'),
            ),

            const Divider(height: 40),

            const Text(
              'Frequently Asked Questions:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            ExpansionTile(
              title: const Text('How can I book a seat for a trip?'),
              children: const [
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                      'Go to the trip details, select your seats, and click the booking button.'),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('Can I cancel my booking?'),
              children: const [
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                      'Yes, go to My Booking page and click on delete button then the booking will be canceled.'),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('What payment methods are available?'),
              children: const [
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                      'Currently, you can pay by cash at the station or use available digital methods if supported.'),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('Will I receive notifications about my trips?'),
              children: const [
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                      'Yes, you will receive in-app notifications about trip updates, delays, or changes.'),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('Can I change my profile information?'),
              children: const [
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                      'Yes, go to your profile page and edit your personal details such as phone number and name.'),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('Is luggage or shipping weight included in my booking?'),
              children: const [
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                      'You can add shipping weight during the booking process, and the cost will be calculated accordingly.'),
                ),
              ],
            ),


            const Divider(height: 40),

          ],
        ),
      ),
    );
  }
}
