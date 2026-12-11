import 'package:caraudit/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class CustomNavBar extends StatelessWidget {
  const CustomNavBar({
    super.key,
    required int currentIndex,
    required this.onTap,
  }) : _currentIndex = currentIndex;

  final Function(int) onTap;
  final int _currentIndex;

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      height: kBottomNavigationBarHeight + 9,
      color: Colors.white,
      elevation: 0,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: <Widget>[
          NavItem(
              onTap: onTap,
              currentIndex: _currentIndex,
              place: 0,
              icon: "ic_my_cars",
              label: "My Cars"),
          const SizedBox(width: 60),
          NavItem(
              onTap: onTap,
              currentIndex: _currentIndex,
              place: 1,
              icon: "ic_my_profile",
              label: "Premium"),
        ],
      ),
    );
  }
}

class NavItem extends StatelessWidget {
  const NavItem({
    super.key,
    required this.onTap,
    required int currentIndex,
    required this.place,
    required this.label,
    required this.icon,
  }) : _currentIndex = currentIndex;

  final Function(int p1) onTap;
  final int _currentIndex;
  final int place;
  final String label;
  final String icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => onTap(place),
        child: Builder(builder: (context) {
          bool selected = _currentIndex == place;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Center(
                child: Column(
                  children: [
                    SvgPicture.asset(
                      'assets/icons/$icon.svg',
                      colorFilter: ColorFilter.mode(
                          kIndigoColor.withOpacity(selected ? 1 : .3),
                          BlendMode.srcIn),
                    ),
                    Text(
                      label,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: kIndigoColor.withOpacity(selected ? 1 : .3)),
                    )
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
