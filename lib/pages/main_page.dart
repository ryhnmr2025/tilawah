import 'package:flutter/material.dart';

import '../core/app_info.dart';
import '../widgets/app_drawer.dart';
import 'search_page.dart';
import 'tabs/bookmark_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/juz_tab.dart';
import 'tabs/surah_tab.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _index = 0;

  static const _titles = [AppInfo.name, 'Daftar Surah', 'Juz', 'Bookmark'];

  void _selectTab(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Cari ayat',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SearchPage()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: AppDrawer(currentIndex: _index, onSelectTab: _selectTab),
      body: IndexedStack(
        index: _index,
        children: [
          HomeTab(onOpenTab: _selectTab),
          const SurahTab(),
          const JuzTab(),
          BookmarkTab(onOpenSurahTab: () => _selectTab(1)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Surah',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Juz',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Bookmark',
          ),
        ],
      ),
    );
  }
}
