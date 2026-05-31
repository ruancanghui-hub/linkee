import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/widgets/lianji_page_decor.dart';
import '../../shared/theme/lianji_layout.dart';
import '../../shared/widgets/lianji_tabbar.dart';
import 'main_controller.dart';
import 'tabs/home_tab.dart';
import 'tabs/mine_tab.dart';
import 'tabs/search_tab.dart';
import 'tabs/study_tab.dart';

class MainPage extends StatelessWidget {
  const MainPage({super.key});

  static const _pages = [HomeTab(), StudyTab(), SearchTab(), MineTab()];

  @override
  Widget build(BuildContext context) {
    final c = Get.put(MainController());
    return LianjiScaleProvider(
      child: LianjiPageDecor(
        child: Material(
          color: Colors.transparent,
          child: SafeArea(
            bottom: false,
            child: Builder(
              builder: (context) {
                final contentBottom = lianjiContentBottomInset(context);
                return Obx(() {
                  final index = c.currentIndex.value;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        bottom: contentBottom,
                        child: IndexedStack(
                          index: index,
                          children: _pages,
                        ),
                      ),
                      Positioned(
                        left: lianjiTabBarHorizontal,
                        right: lianjiTabBarHorizontal,
                        bottom: lianjiTabBarBottom +
                            MediaQuery.paddingOf(context).bottom +
                            lianjiHomeIndicatorHeight +
                            lianjiHomeIndicatorBottom,
                        child: LianjiTabBar(
                          currentIndex: index,
                          onTap: c.switchTab,
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: lianjiHomeIndicatorBottom +
                            MediaQuery.paddingOf(context).bottom,
                        child: const Center(child: LianjiHomeIndicator()),
                      ),
                    ],
                  );
                });
              },
            ),
          ),
        ),
      ),
    );
  }
}
