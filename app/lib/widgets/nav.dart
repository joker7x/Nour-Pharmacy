import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/tokens.dart';

/// The one bar of five, Corely's order, the same on every tab screen:
/// sale, invoices, inventory, purchase, more. Everything else lives in more.
class NavDest {
  const NavDest(this.route, this.label, this.icon, this.activeIcon);
  final String route;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const List<NavDest> kNavDests = [
  NavDest('/home', 'نقطة البيع', Icons.shopping_cart_outlined,
      Icons.shopping_cart_rounded),
  NavDest('/invoices', 'الفواتير', Icons.receipt_long_outlined,
      Icons.receipt_long_rounded),
  NavDest('/inventory', 'المخزون', Icons.inventory_2_outlined,
      Icons.inventory_2_rounded),
  NavDest('/purchase', 'المشتريات', Icons.local_shipping_outlined,
      Icons.local_shipping_rounded),
  NavDest('/more', 'المزيد', Icons.more_horiz_rounded, Icons.more_horiz_rounded),
];

class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.active});

  final int active;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      color: palette.surface,
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Row(
        children: [
          for (var i = 0; i < kNavDests.length; i++)
            Expanded(
              child: InkWell(
                onTap: i == active ? null : () => context.go(kNavDests[i].route),
                // Every item is the same height, so no label can sit on a
                // different line from its neighbours.
                child: SizedBox(
                  height: 56,
                  // The item is one height everywhere; where the bar is a
                  // little shorter than the item, it shrinks by the pixel
                  // instead of clipping the label.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 30,
                      width: 56,
                      decoration: BoxDecoration(
                        color: i == active ? palette.tint : Colors.transparent,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        i == active
                            ? kNavDests[i].activeIcon
                            : kNavDests[i].icon,
                        size: 19,
                        color: i == active ? palette.accent : palette.muted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      kNavDests[i].label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            i == active ? FontWeight.w600 : FontWeight.w400,
                        color: i == active ? palette.accent : palette.muted,
                      ),
                    ),
                    ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
