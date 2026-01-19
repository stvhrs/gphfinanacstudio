import 'package:flutter/material.dart';
import 'package:gphfinance/create%20invoice/create_invoices.dart';
import 'package:gphfinance/book/stream_books.dart';
import 'package:gphfinance/main.dart';
import 'package:gphfinance/mutasi/mutasi.dart';
import 'package:gphfinance/mutasi/mutasi_bulanan.dart';
import 'package:gphfinance/stream_invoices.dart';

// Class kecil untuk membungkus data navigasi menjadi satu
class _NavigationDestination {
  const _NavigationDestination({
    required this.icon,
    required this.label,
    required this.page,
  });

  final IconData icon;
  final String label;
  final Widget page;
}

class Home extends StatefulWidget {
  const Home({Key? key, required this.title}) : super(key: key);
  final String title;

  @override
  _HomeState createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selectedIndex = 0;

  // Mendefinisikan semua tujuan navigasi dalam satu daftar.
  // Ini adalah "sumber kebenaran tunggal" untuk menu dan halaman.
  // Widget halaman (e.g., InvoicesTableStream()) hanya dibuat satu kali,
  // sehingga state mereka tetap terjaga.
  final List<_NavigationDestination> _destinations = [ _NavigationDestination(
      icon: Icons.calendar_month,
      label: 'Mutasi Bulanan',
      // Anda bisa menggunakan widget yang sama jika sudah responsif,
      // atau gunakan widget yang berbeda seperti ini:
      // page: isMobile ? MutasiBulanan() : MutasiBulananDesktop(),
      page: isMobile ? MutasiBulanan() : MutasiBulananDesktop(),
    ),
    _NavigationDestination(
      icon: Icons.sync_alt,
      label: 'Mutasi Saldo',
      page: MutasiPage(),
    ),
    _NavigationDestination(
      icon: Icons.table_view_rounded,
      label: 'Transaksi Buku',
      page: InvoicesTableStream(),
    ),
    _NavigationDestination(
      icon: Icons.book,
      label: 'Data Buku',
      page: BookTableStream(),
    ),
    _NavigationDestination(
      icon: Icons.add_circle_outline,
      label: 'Create Transaksi',
      page: CreateInvoices(),
    ),
   
  ];

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 650;

    return Scaffold(
      // Body ditentukan berdasarkan layout, dan layout akan memilih halaman yang benar.
      body: isMobile ? _buildMobileLayout() : _buildDesktopLayout(),
      bottomNavigationBar: isMobile ? _buildBottomNavigationBar() : null,
    );
  }

  // --- WIDGET UNTUK TAMPILAN DESKTOP ---
  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // --- SIDE MENU KUSTOM ---
        Container(
          width: 250,
          color: const Color.fromARGB(255, 47, 47, 47),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Image.asset('assets/logo.png', fit: BoxFit.contain),
                  ),
                ),
              ),
              // Daftar Menu dibuat secara dinamis dari _destinations
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: _destinations.asMap().entries.map((entry) {
                    final index = entry.key;
                    final destination = entry.value;
                    return _buildMenuItem(
                      index: index,
                      icon: destination.icon,
                      title: destination.label,
                    );
                  }).toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'CV Gubuk Pustaka Harmoni',
                  style: TextStyle(
                      fontSize: 15, color: Colors.white.withOpacity(0.7)),
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1),
        // Halaman Konten Utama
        Expanded(
          child: _destinations[_selectedIndex].page,
        ),
      ],
    );
  }

  // --- WIDGET UNTUK TAMPILAN MOBILE ---
  Widget _buildMobileLayout() {
    // Body untuk mobile adalah halaman yang sedang dipilih
    return _destinations[_selectedIndex].page;
  }

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: _selectedIndex,
      onTap: (int index) {
        setState(() {
          _selectedIndex = index;
        });
      },
      type: BottomNavigationBarType.fixed, // Label selalu terlihat
      // Item dibuat secara dinamis dari _destinations
      items: _destinations.map((destination) {
        return BottomNavigationBarItem(
          icon: Icon(destination.icon),
          label: destination.label,
        );
      }).toList(),
    );
  }

  // --- WIDGET HELPER UNTUK MEMBUAT ITEM MENU ---
  Widget _buildMenuItem({
    required int index,
    required IconData icon,
    required String title,
  }) {
    final bool isSelected = _selectedIndex == index;
    return Container(
      color: isSelected
          ? Theme.of(context).colorScheme.secondary.withOpacity(0.3)
          : Colors.transparent,
      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
      child: ListTile(
        visualDensity: const VisualDensity(vertical: -2.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        leading: Icon(icon, color: Colors.white, size: 20),
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        onTap: () {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}
