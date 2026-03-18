import 'package:flutter/material.dart';
import '../widgets/vibetune_snackbar.dart';

class ExploreScreen extends StatelessWidget {
  final ValueChanged<int> onTabSelected;

  const ExploreScreen({super.key, required this.onTabSelected});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030303),
      appBar: AppBar(
        title: const Text('Explore', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white), 
            onPressed: () => onTabSelected(3),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _categoryRow(context, 'New releases', Icons.new_releases_outlined),
          _categoryRow(context, 'Charts', Icons.bar_chart_outlined),
          _categoryRow(context, 'Moods & genres', Icons.mood_outlined),
          const SizedBox(height: 32),
          const Text('Trending', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _placeholderCard(context, 'Bollywood Top 50'),
          _placeholderCard(context, 'Global Top 100'),
          _placeholderCard(context, 'Viral Hits'),
        ],
      ),
    );
  }

  Widget _categoryRow(BuildContext context, String title, IconData icon) {
    return GestureDetector(
      onTap: () {
        VibeTuneSnackBar.show(
          context,
          message: '$title coming soon! 🚀',
          type: SnackBarType.info,
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1F1F1F),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(width: 16),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _placeholderCard(BuildContext context, String title) {
    return GestureDetector(
      onTap: () {
        VibeTuneSnackBar.show(
          context,
          message: 'Chart $title coming soon! 📈',
          type: SnackBarType.info,
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 100,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white.withAlpha(20), Colors.white.withAlpha(5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
