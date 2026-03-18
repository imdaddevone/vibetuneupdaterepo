import 'package:flutter/material.dart';

enum SnackBarType { success, error, info, action }

class VibeTuneSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    SnackBarType type = SnackBarType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    
    IconData icon;
    Color accentColor;
    
    switch (type) {
      case SnackBarType.success:
        icon = Icons.check_circle_outline_rounded;
        accentColor = const Color(0xFF4CAF50);
        break;
      case SnackBarType.error:
        icon = Icons.error_outline_rounded;
        accentColor = const Color(0xFFFF5252);
        break;
      case SnackBarType.action:
        icon = Icons.bolt_rounded;
        accentColor = const Color(0xFF6C63FF);
        break;
      case SnackBarType.info:
        icon = Icons.auto_awesome_rounded;
        accentColor = Colors.white70;
        break;
    }

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(icon, color: accentColor, size: 24),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        backgroundColor: const Color(0xFF1F1F1F).withAlpha(240),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Colors.white.withAlpha(20),
            width: 1,
          ),
        ),
        duration: duration,
      ),
    );
  }
}
