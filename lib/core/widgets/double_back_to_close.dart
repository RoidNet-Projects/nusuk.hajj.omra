import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DoubleBackToCloseWrapper extends StatefulWidget {
  final Widget child;
  final bool canPop;
  final VoidCallback? onPop;

  const DoubleBackToCloseWrapper({
    super.key,
    required this.child,
    this.canPop = false,
    this.onPop,
  });

  @override
  State<DoubleBackToCloseWrapper> createState() => _DoubleBackToCloseWrapperState();
}

class _DoubleBackToCloseWrapperState extends State<DoubleBackToCloseWrapper> {
  DateTime? _lastBackPress;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Always intercept to handle custom logic
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // If the inner navigator can pop, perform the pop
        if (widget.canPop || Navigator.of(context).canPop()) {
          try {
            if (widget.onPop != null) {
              widget.onPop!();
            } else {
              Navigator.of(context).maybePop();
            }
          } catch (e) {
            debugPrint('Error popping route: $e');
          }
          return;
        }

        // Double back to exit logic
        final now = DateTime.now();
        if (_lastBackPress == null ||
            now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
          _lastBackPress = now;
          
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'اضغط مرة أخرى للخروج',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Almarai'),
              ),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.all(20),
            ),
          );
        } else {
          SystemNavigator.pop();
        }
      },
      child: widget.child,
    );
  }
}
