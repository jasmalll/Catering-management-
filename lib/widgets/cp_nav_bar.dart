import 'package:flutter/material.dart';
import '../theme/cp_design.dart';

class CpNavItem {
  const CpNavItem(this.icon, this.activeIcon, this.label);
  final IconData icon, activeIcon;
  final String label;
}

/// Bottom navigation: four destinations (two each side) with a centre "add" action.
/// The selected item gets an animated pill and bolder label.
class CpNavBar extends StatelessWidget {
  const CpNavBar({super.key, required this.index, required this.onSelect, required this.onAdd, required this.items});
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final List<CpNavItem> items; // expects exactly 4

  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return Container(
      decoration: BoxDecoration(color: p.surface, border: Border(top: BorderSide(color: p.border))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(children: [
            for (var i = 0; i < 2; i++) Expanded(child: _item(context, p, i)),
            SizedBox(
              width: 72,
              child: Center(
                child: Semantics(
                  button: true,
                  label: 'Add new entry',
                  child: GestureDetector(
                    onTap: onAdd,
                    child: Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: p.brand,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [BoxShadow(color: p.brand.withOpacity(p.dark ? .25 : .30), blurRadius: 16, offset: const Offset(0, 6))],
                      ),
                      child: Icon(Icons.add_rounded, color: p.onBrand, size: 28),
                    ),
                  ),
                ),
              ),
            ),
            for (var i = 2; i < 4; i++) Expanded(child: _item(context, p, i)),
          ]),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, CpPalette p, int i) {
    final selected = index == i;
    final color = selected ? p.brand : p.faint;
    return InkWell(
      onTap: () => onSelect(i),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: selected ? 52 : 36,
          height: 30,
          decoration: BoxDecoration(color: selected ? p.brandSoft : Colors.transparent, borderRadius: BorderRadius.circular(15)),
          child: Icon(selected ? items[i].activeIcon : items[i].icon, size: 22, color: color),
        ),
        const SizedBox(height: 3),
        Text(items[i].label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: color)),
      ]),
    );
  }
}
