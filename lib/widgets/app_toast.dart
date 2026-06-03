import 'package:flutter/material.dart';

enum ToastType { success, error, info }

void showAppToast(BuildContext context, String message, {ToastType type = ToastType.info}) {
  final colors = {
    ToastType.success: Colors.green,
    ToastType.error: Colors.red,
    ToastType.info: const Color(0xFFFF6600),
  };
  final icons = {
    ToastType.success: Icons.check_circle,
    ToastType.error: Icons.error,
    ToastType.info: Icons.info,
  };

  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ToastWidget(
      message: message,
      color: colors[type]!,
      icon: icons[type]!,
      onDismiss: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
  Future.delayed(const Duration(seconds: 3), () {
    if (entry.mounted) entry.remove();
  });
}

class _ToastWidget extends StatefulWidget {
  final String message;
  final Color color;
  final IconData icon;
  final VoidCallback onDismiss;

  const _ToastWidget({
    required this.message,
    required this.color,
    required this.icon,
    required this.onDismiss,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _slideAnim = Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(_controller);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnim,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border(left: BorderSide(color: widget.color, width: 4)),
              ),
              child: Row(
                children: [
                  Icon(widget.icon, color: widget.color, size: 22),
                  const SizedBox(width: 12),
                  Expanded(child: Text(widget.message, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                  GestureDetector(onTap: widget.onDismiss, child: Icon(Icons.close, size: 18, color: Colors.grey[400])),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
