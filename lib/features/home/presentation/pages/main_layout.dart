import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';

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
      canPop: false, // We always intercept to handle the logic
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // If the page itself can pop (handled by GoRouter or Navigator)
        if (widget.canPop) {
          if (widget.onPop != null) {
            widget.onPop!();
          } else {
            context.pop();
          }
          return;
        }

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

class MainLayout extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainLayout({
    super.key,
    required this.navigationShell,
  });

  void _onTap(BuildContext context, int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Check if we can pop within the current branch
    final bool canPop = navigationShell.shouldPop;
    
    return DoubleBackToCloseWrapper(
      canPop: canPop,
      onPop: () => navigationShell.pop(),
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) => _onTap(context, index),
          selectedItemColor: AppColors.primary,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
            BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: 'المفضلة'),
            BottomNavigationBarItem(icon: Icon(Icons.radio_button_checked), label: 'المسبحة'),
            BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'القرآن'),
          ],
        ),
      ),
    );
  }
}
