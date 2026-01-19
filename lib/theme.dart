import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData theme = ThemeData(scaffoldBackgroundColor: Colors.grey.shade50,cardColor: Colors.white,
      useMaterial3: true,

        // 2. Tentukan warna utama (seed color)
        // Flutter akan secara cerdas menghasilkan palet warna yang harmonis
        // dari warna utama ini (primary, secondary, surface, dll.)
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
        ),

        // 3. (Opsional) Atur style spesifik untuk komponen
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white, // Warna untuk title dan ikon
        ),
        
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white, // Warna teks tombol
          ),
        ),

      
        
        // Atur agar warna header tabel juga konsisten
        dataTableTheme: DataTableThemeData(
          headingRowColor: MaterialStateProperty.all(Colors.green.withOpacity(0.1)),
        ),
      
    // textTheme: TextTheme(bodyMedium: TextStyle(fontSize: 11)),
    inputDecorationTheme: InputDecorationTheme(
      prefixIconColor: Colors.grey.shade600,hintStyle:  
       TextStyle(fontSize: 12.0), // Ukuran teks

      filled: true,
      // labelStyle: TextStyle(fontSize: 12, color: Colors.grey.shade600),
      fillColor: Colors.grey[200],
// background abu-abu
      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      border: UnderlineInputBorder(
        borderSide: BorderSide(color: Colors.grey, width: 4),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(15), // hanya top kiri & kanan
        ),
      ),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: Colors.grey, width: 1),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(15),
        ),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: Colors.green, width: 2),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(15),
        ),
      ),
    ),
  );
}
