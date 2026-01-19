// lib/screens/laporan_page.dart

import 'package:flutter/material.dart';
import 'package:gphfinance/hutang/firebase_service.dart';
import 'package:gphfinance/hutang/model_transaksi.dart';
import 'package:collection/collection.dart';
import 'package:intl/intl.dart';
// lib/screens/laporan_page.dart

import 'package:flutter/material.dart';

import 'package:intl/intl.dart';
// lib/screens/mutasi_bulanan.dart

import 'package:flutter/material.dart';
import 'package:gphfinance/hutang/firebase_service.dart';
import 'package:gphfinance/hutang/model_transaksi.dart';
import 'package:collection/collection.dart';
import 'package:intl/intl.dart';

class MutasiBulanan extends StatefulWidget {
  const MutasiBulanan({super.key});

  @override
  State<MutasiBulanan> createState() => _MutasiBulananState();
}

class _MutasiBulananState extends State<MutasiBulanan> {
  final FirebaseService _firebaseService = FirebaseService();
  final numberFormatter = NumberFormat("#,##0", "id_ID");

  int _selectedYear = DateTime.now().year;
  int _selectedStartMonth = DateTime.now().month;
  int _selectedEndMonth = DateTime.now().month;

  final List<int> _years =
      List.generate(5, (index) => DateTime.now().year - index);
  final List<String> _months = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli',
    'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  @override
  Widget build(BuildContext context) {
    // Menentukan lebar container berdasarkan lebar layar
    double containerWidth = MediaQuery.of(context).size.width > 800
        ? MediaQuery.of(context).size.width * 0.7
        : double.infinity; // Lebar penuh di mobile

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: Container(
            width: containerWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildFilterSection(),
                const SizedBox(height: 16),
                _buildReportSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Wrap( // Menggunakan Wrap agar filter bisa turun ke bawah jika tidak cukup
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8.0,
        runSpacing: 8.0,
        children: [
          _buildDropdown(
              _selectedYear,
              _years
                  .map((y) => DropdownMenuItem(value: y, child: Text(y.toString())))
                  .toList(),
              (val) => setState(() => _selectedYear = val!)),
          _buildDropdown(
              _selectedStartMonth,
              List.generate(
                  12,
                  (i) => DropdownMenuItem(
                      value: i + 1, child: Text(_months[i]))).toList(),
              (val) {
            if (val != null && val <= _selectedEndMonth) {
              setState(() => _selectedStartMonth = val);
            }
          }),
          const Icon(Icons.arrow_forward, size: 16),
          _buildDropdown(
              _selectedEndMonth,
              List.generate(
                  12,
                  (i) => DropdownMenuItem(
                      value: i + 1, child: Text(_months[i]))).toList(),
              (val) {
            if (val != null && val >= _selectedStartMonth) {
              setState(() => _selectedEndMonth = val);
            }
          }),
        ],
      ),
    );
  }

  Widget _buildDropdown<T>(
      T value, List<DropdownMenuItem<T>> items, ValueChanged<T?> onChanged) {
    return DropdownButton<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      underline: const SizedBox(),
    );
  }

  Widget _buildReportSection() {
    return StreamBuilder<List<Transaksi>>(
      stream: _firebaseService.getTransaksiStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text("Tidak ada data transaksi."));
        }

        final semuaTransaksi = snapshot.data!;
        final startDate = DateTime(_selectedYear, _selectedStartMonth, 1);
        final endDate = DateTime(_selectedYear, _selectedEndMonth + 1, 0, 23, 59, 59);

        final saldoAwal = semuaTransaksi
            .where((tx) =>
                DateTime.fromMillisecondsSinceEpoch(tx.tanggal).isBefore(startDate))
            .fold<num>(0, (sum, item) => sum + item.jumlah);

        final transaksiPeriodeIni = semuaTransaksi.where((tx) {
          final tgl = DateTime.fromMillisecondsSinceEpoch(tx.tanggal);
          return !tgl.isBefore(startDate) && !tgl.isAfter(endDate);
        }).toList();

        final Map<String, num> pemasukan = {
          for (var e in KategoriPemasukan.values) e.name: 0
        };
        final Map<String, num> pengeluaran = {
          for (var e in KategoriPengeluaran.values) e.name: 0
        };

        for (var tx in transaksiPeriodeIni) {
          if (tx.tipe == TipeTransaksi.pemasukan) {
            pemasukan.update(tx.kategori, (value) => value + tx.jumlah,
                ifAbsent: () => tx.jumlah);
          } else {
            pengeluaran.update(tx.kategori, (value) => value + tx.jumlah.abs(),
                ifAbsent: () => tx.jumlah.abs());
          }
        }

        final totalPemasukan =
            pemasukan.values.fold<num>(0, (sum, item) => sum + item);
        final totalPengeluaran =
            pengeluaran.values.fold<num>(0, (sum, item) => sum + item);
        final labaRugi = totalPemasukan - totalPengeluaran;
        final saldoAkhir = saldoAwal + labaRugi;

        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _buildReportHeader(),
              _buildReportRow('Saldo Awal', saldoAwal,
                  color: Colors.blue.shade100, isHeader: true),
              _buildSectionHeader('Pemasukan :'),
              ...KategoriPemasukan.values.mapIndexed((i, k) =>
                  _buildReportRow(k.name, pemasukan[k.name] ?? 0,
                      index: i, isSubItem: true)),
              _buildReportRow('Total Pemasukan', totalPemasukan,
                  color: Colors.green.shade100, isTotal: true),
              _buildSectionHeader('Pengeluaran :'),
              ...KategoriPengeluaran.values.mapIndexed((i, k) =>
                  _buildReportRow(k.name, pengeluaran[k.name] ?? 0,
                      index: i, isSubItem: true)),
              _buildReportRow('Total Pengeluaran', totalPengeluaran,
                  color: Colors.red.shade100, isTotal: true),
              _buildReportRow('Laba / Rugi', labaRugi,
                  color: Colors.indigo.shade100),
              _buildReportRow('Saldo Akhir', saldoAkhir,
                  color: Colors.blue.shade100, isHeader: true),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReportHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      width: double.infinity,
      child: Column(
        children: [
          const Text("CV Gubuk Pustaka Harmoni",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
          Text(
            "Laporan Kas Periode ${_months[_selectedStartMonth - 1]} - ${_months[_selectedEndMonth - 1]} $_selectedYear",
            style: const TextStyle(fontSize: 16, color: Colors.grey),
            textAlign: TextAlign.center, // Agar rapi di mobile
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: Colors.white,
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  // Widget _buildReportRowMasuk dan _buildReportRow digabung menjadi satu
  Widget _buildReportRow(String label, num value,
      {bool isTotal = false,
      int index = 1,
      bool isSubItem = false,
      Color? color,
      bool isHeader = false}) {
    // String format untuk nama kategori
    final formattedLabel = label.replaceAll('_', ' ').substring(0, 1).toUpperCase() +
        label.replaceAll('_', ' ').substring(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: index.isEven && !isTotal && !isHeader
          ? Colors.grey.shade200
          : (color ?? Colors.white),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Kolom Kiri: Label
          Padding(
            padding: EdgeInsets.only(left: isSubItem ? 20 : 0),
            child: Text(
              formattedLabel,
              style: TextStyle(
                fontWeight: isTotal || isHeader ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          // Kolom Kanan: Nilai
          Text(
            "Rp ${numberFormatter.format(value)}",
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: isTotal || isHeader ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
class MutasiBulananDesktop extends StatefulWidget {
  const MutasiBulananDesktop({super.key});

  @override
  State<MutasiBulananDesktop> createState() => _MutasiBulananState2();
}

class _MutasiBulananState2 extends State<MutasiBulananDesktop> {
  final FirebaseService _firebaseService = FirebaseService();
  final numberFormatter = NumberFormat("#,##0", "id_ID");

  int _selectedYear = DateTime.now().year;
  int _selectedStartMonth = DateTime.now().month;
  int _selectedEndMonth = DateTime.now().month;

  final List<int> _years =
      List.generate(5, (index) => DateTime.now().year - index);
  final List<String> _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
   
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child:Center(
            child:  Container(
         
          width: MediaQuery.of(context).size.width * 0.7,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Filter tidak perlu di dalam Card agar lebih menyatu
                _buildFilterSection(),
                const SizedBox(height: 16),
                _buildReportSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildDropdown(
              _selectedYear,
              _years
                  .map((y) =>
                      DropdownMenuItem(value: y, child: Text(y.toString())))
                  .toList(),
              (val) => setState(() => _selectedYear = val!)),
        
          _buildDropdown(
              _selectedStartMonth,
              List.generate(
                  12,
                  (i) => DropdownMenuItem(
                      value: i + 1, child: Text(_months[i]))).toList(), (val) {
            if (val != null && val <= _selectedEndMonth)
              setState(() => _selectedStartMonth = val);
          }),
        SizedBox(width: 6,),
               Icon(Icons.forward_rounded,size: 16,),
        SizedBox(width: 8,),

          
          
          _buildDropdown(
              _selectedEndMonth,
              List.generate(
                  12,
                  (i) => DropdownMenuItem(
                      value: i + 1, child: Text(_months[i]))).toList(), (val) {
            if (val != null && val >= _selectedStartMonth)
              setState(() => _selectedEndMonth = val);
          }),
        ],
      ),
    );
  }

  // Helper untuk dropdown agar lebih rapi
  Widget _buildDropdown<T>(
      T value, List<DropdownMenuItem<T>> items, ValueChanged<T?> onChanged) {
    return DropdownButton<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      underline: const SizedBox(), // Menghilangkan garis bawah
    );
  }

  Widget _buildReportSection() {
    return StreamBuilder<List<Transaksi>>(
      stream: _firebaseService.getTransaksiStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.isEmpty)
          return const Center(child: Text("Tidak ada data transaksi."));

        final semuaTransaksi = snapshot.data!;
        final startDate = DateTime(_selectedYear, _selectedStartMonth, 1);
        final endDate =
            DateTime(_selectedYear, _selectedEndMonth + 1, 0, 23, 59, 59);

        // Kalkulasi Saldo Awal
        final saldoAwal = semuaTransaksi
            .where((tx) => DateTime.fromMillisecondsSinceEpoch(tx.tanggal)
                .isBefore(startDate))
            .fold<num>(0, (sum, item) => sum + item.jumlah);

        final transaksiPeriodeIni = semuaTransaksi.where((tx) {
          final tgl = DateTime.fromMillisecondsSinceEpoch(tx.tanggal);
          return !tgl.isBefore(startDate) && !tgl.isAfter(endDate);
        }).toList();

        // Kalkulasi Rincian Pemasukan & Pengeluaran
        final Map<String, num> pemasukan = {
          for (var e in KategoriPemasukan.values) e.name: 0
        };
        final Map<String, num> pengeluaran = {
          for (var e in KategoriPengeluaran.values) e.name: 0
        };

        for (var tx in transaksiPeriodeIni) {
          if (tx.tipe == TipeTransaksi.pemasukan) {
            pemasukan.update(tx.kategori, (value) => value + tx.jumlah,
                ifAbsent: () => tx.jumlah);
          } else {
            pengeluaran.update(tx.kategori, (value) => value + tx.jumlah.abs(),
                ifAbsent: () => tx.jumlah.abs());
          }
        }

        final totalPemasukan =
            pemasukan.values.fold<num>(0, (sum, item) => sum + item);
        final totalPengeluaran =
            pengeluaran.values.fold<num>(0, (sum, item) => sum + item);
        final labaRugi = totalPemasukan - totalPengeluaran;
        final saldoAkhir = saldoAwal + labaRugi;

        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _buildReportHeader(),
              _buildReportRowMasuk('Saldo Awal', saldoAwal,
                  color: Colors.blue.shade100, isHeader: true),
              _buildSectionHeader('Pemasukan :'),
              ...KategoriPemasukan.values.mapIndexed((i,k) => _buildReportRowMasuk(
                  k.name, pemasukan[k.name] ?? 0,index: i,
                  isSubItem: true)),
              _buildReportRowMasuk('Total Pemasukan', totalPemasukan,
                  color: Colors.green.shade100, isTotal: true),
              _buildSectionHeader('Pengeluaran :'),
              ...KategoriPengeluaran.values.mapIndexed((i,k) => _buildReportRow(
                  k.name, pengeluaran[k.name] ?? 0,index: i,
                  isSubItem: true)),
              _buildReportRow('Total Pengeluaran', totalPengeluaran,
                  color: Colors.red.shade100, isTotal: true),
              _buildReportRowMasuk('Laba / Rugi', labaRugi,
                  color: Colors.blue.shade100),
              _buildReportRowMasuk('Saldo Akhir', saldoAkhir,
                  color: Colors.blue.shade100, isHeader: true),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReportHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      width: double.infinity,
      child: Column(
        children: [
          // Ganti dengan logo Anda
         
          const Text("CV Gubuk Pustaka Harmoni",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
          Text(
            "Laporan Kas Periode ${_months[_selectedStartMonth - 1]} - ${_months[_selectedEndMonth - 1]} $_selectedYear",
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: Colors.white,
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildReportRowMasuk(String label, num value,
      {bool isTotal = false,int index=1,
      bool isSubItem = false,
      Color? color,
      bool isHeader = false}) {
    final labelStyle = TextStyle(
      fontWeight: isTotal || isHeader ? FontWeight.bold : FontWeight.normal,
      color: color,
    );
    final valueStyle = TextStyle(
      fontWeight: isTotal || isHeader ? FontWeight.bold : FontWeight.normal,
      color: color,
    );

    return Container(
      padding:
          EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color:index.isEven?Colors.grey.shade200: isTotal
          ? color
          : (isHeader ? Colors.blue.shade100 : Colors.white),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: EdgeInsets.only(left: isSubItem ? 120 : 0),
              child: Text(
                label.replaceAll('_', ' ').substring(0, 1).toUpperCase() +
                    label.replaceAll('_', ' ').substring(1),
               
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text("Rp.",
                   ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    numberFormatter.format(value),
                    textAlign: TextAlign.right,
                    
                  ),
                ),
              ],
            ),
          ),
          Spacer(
            flex: 3,
          )
        ],
      ),
    );
  }

  Widget _buildReportRow(String label, num value,
      {bool isTotal = false,int index=1,
      bool isSubItem = false,
      Color? color,
      bool isHeader = false}) {
    final labelStyle = TextStyle(
      fontWeight: isTotal || isHeader ? FontWeight.bold : FontWeight.normal,
      color: color,
    );
    final valueStyle = TextStyle(
      fontWeight: isTotal || isHeader ? FontWeight.bold : FontWeight.normal,
      color: color,
    );

    return Container(
      padding:
          EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color:index.isEven?Colors.grey.shade200: isTotal
          ? color
          : (isHeader ? Colors.blue.shade100 : Colors.white),
      child: Row(
        children: [
         Expanded(
            flex: 8 ,
            child: Padding(
              padding: EdgeInsets.only(left: isSubItem ? 120 : 0),
              child: Text(
                label.replaceAll('_', ' ').substring(0, 1).toUpperCase() +
                    label.replaceAll('_', ' ').substring(1),
               
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text("Rp.",textAlign: TextAlign.right,
                   ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    numberFormatter.format(value),
                    textAlign: TextAlign.right,
                    
                  ),
                ),
              ],
            ),
          ),
       
        ],
      ),
    );
  }
}
