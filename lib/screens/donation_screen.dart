import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/vibetune_snackbar.dart';

class DonationScreen extends StatelessWidget {
  const DonationScreen({super.key});

  Future<void> _launchUPI(BuildContext context, double amount) async {
    final String upiId = '7359085374@ybl';
    final String payeeName = 'VibeTune Developer';
    final String transactionNote = 'Support VibeTune';
    
    // Standardize amount to 2 decimal places
    final String amountStr = amount.toStringAsFixed(2);

    // UPI URL format - using a simpler version first
    final String url = 'upi://pay?pa=$upiId&pn=${Uri.encodeComponent(payeeName)}&am=$amountStr&cu=INR&tn=${Uri.encodeComponent(transactionNote)}';
    
    final Uri uri = Uri.parse(url);

    try {
      // Try launching directly first - deep links can be picky with canLaunchUrl
      final bool launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      
      if (!launched && context.mounted) {
        VibeTuneSnackBar.show(
          context,
          message: 'Could not open payment app. Please try again or check if a UPI app is installed.',
          type: SnackBarType.error,
        );
      }
    } catch (e) {
      debugPrint('Error launching UPI: $e');
      // Fallback: try canLaunchUrl logic if direct fails
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else if (context.mounted) {
          VibeTuneSnackBar.show(
            context,
            message: 'No UPI app found. Please install PhonePe, GPay, or Paytm.',
            type: SnackBarType.error,
          );
        }
      } catch (innerE) {
        if (context.mounted) {
          VibeTuneSnackBar.show(
            context,
            message: 'Error: $innerE',
            type: SnackBarType.error,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030303),
      appBar: AppBar(
        title: const Text('Support VibeTune', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            // Header Icon
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF6C63FF).withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Color(0xFF6C63FF),
                size: 64,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Buy me a treat!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your support helps keep VibeTune free and open source. Every small contribution counts!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.white70,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 48),
            
            // Donation Options
            _donationCard(
              context,
              icon: Icons.coffee_rounded,
              title: 'Buy me a Tea',
              amount: 10,
              color: Colors.orangeAccent,
              description: 'A small boost for coding.',
            ),
            const SizedBox(height: 16),
            _donationCard(
              context,
              icon: Icons.fastfood_rounded,
              title: 'Buy me Snacks',
              amount: 30,
              color: Colors.yellowAccent,
              description: 'Keep the momentum going.',
            ),
            const SizedBox(height: 16),
            _donationCard(
              context,
              icon: Icons.restaurant_rounded,
              title: 'Buy me Lunch',
              amount: 100,
              color: Colors.greenAccent,
              description: 'Fuel for a full day of features!',
            ),
            
            const SizedBox(height: 48),
            const SizedBox(height: 100), // Bottom spacing
          ],
        ),
      ),
    );
  }

  Widget _donationCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required double amount,
    required Color color,
    required String description,
  }) {
    return GestureDetector(
      onTap: () => _launchUPI(context, amount),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withAlpha(30)),
          boxShadow: [
            BoxShadow(
              color: color.withAlpha(10),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withAlpha(20),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.white.withAlpha(150),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '₹${amount.toInt()}',
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
