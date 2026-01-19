
import 'dart:typed_data';

import 'package:firebase_database/firebase_database.dart';
import 'package:gphfinance/hutang/model_transaksi.dart';import 'package:firebase_storage/firebase_storage.dart'; // <-- ADD THIS IMPORT


class FirebaseService {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();  final FirebaseStorage _storage = FirebaseStorage.instance; // <-- ADD STORAGE INSTANCE

  Future<void> updateTransaksi(String transaksiId, Transaksi transaksiUpdate) async {
    try {
      // Langsung update data transaksi di path spesifik
      await _dbRef.child('transaksi').child(transaksiId).update(transaksiUpdate.toMap());
      // Setelah update, panggil fungsi untuk kalkulasi ulang semua saldo
      await _kalkulasiUlangSemuaSaldo();
    } catch (e) {
      print("Error update transaksi: $e");
    }
  }

  // SEMPURNAKAN: Fungsi hapusTransaksi dengan kalkulasi ulang saldo
  Future<void> hapusTransaksi(String transaksiId) async {
    try {
      await _dbRef.child('transaksi').child(transaksiId).remove();
      // Setelah hapus, panggil fungsi untuk kalkulasi ulang semua saldo
      await _kalkulasiUlangSemuaSaldo();
    } catch (e) {
      print("Error hapus transaksi: $e");
    }
  }

  // FUNGSI HELPER BARU: Untuk mengkalkulasi ulang saldo setelah edit/delete
  Future<void> _kalkulasiUlangSemuaSaldo() async {
    final transaksiSnapshot = await _dbRef.child('transaksi').orderByChild('tanggal').get();
    if (!transaksiSnapshot.exists) {
       await _dbRef.child('saldo_utama').set(0);
       return;
    }
    
    final data = transaksiSnapshot.value as Map<dynamic, dynamic>;
    num saldoBerjalan = 0;
    Map<String, dynamic> updates = {};
    
    // Urutkan key berdasarkan tanggal
    final sortedKeys = data.keys.toList()
      ..sort((a, b) => data[a]['tanggal'].compareTo(data[b]['tanggal']));

    for (var key in sortedKeys) {
      final transaksiMap = data[key] as Map<dynamic, dynamic>;
      saldoBerjalan += (transaksiMap['jumlah'] ?? 0) as num;
      // Siapkan update untuk saldoSetelah di setiap transaksi
      updates['/transaksi/$key/saldo_setelah'] = saldoBerjalan;
    }

    // Update saldo_utama dengan nilai saldo terakhir
    updates['/saldo_utama'] = saldoBerjalan;
    
    // Lakukan multi-path update untuk semua perubahan
    await _dbRef.update(updates);
  }
  Future<void> tambahHutang(Hutang hutang) async {
    try {
      // Cukup push data hutang baru
      await _dbRef.child('daftar_hutang').push().set({
        'nama': hutang.nama,
        'total_hutang': hutang.totalHutang,
        'tipe': hutang.tipe,
        'catatan': hutang.catatan,
        'history_pembayaran': null, // Awalnya kosong
      });
    } catch (e) {
      print("Error menambah hutang: $e");
    }
  }

  // KEMBALIKAN FUNGSI INI untuk membaca saldo utama dengan efisien
  Stream<num> getSaldoStream() {
    return _dbRef.child('saldo_utama').onValue.map((event) {
      return (event.snapshot.value ?? 0) as num;
    });
  }
 Future<String> uploadBukti(Uint8List fileBytes, String fileName) async {
    try {
      final ref = _storage.ref('bukti_transaksi/$fileName');
      UploadTask uploadTask = ref.putData(fileBytes);
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print("Error uploading file: $e");
      rethrow;
    }
  }

  // --- NEW: Method to delete a file from Firebase Storage ---
  Future<void> deleteBukti(String fileUrl) async {
    if (fileUrl.isEmpty) return;
    try {
      await _storage.refFromURL(fileUrl).delete();
    } catch (e) {
      // Ignore errors if file doesn't exist
      print("Error deleting file (might not exist): $e");
    }
  }

  Future<void> tambahTransaksi(Transaksi transaksi) async {
    // This logic now requires the saldo to be calculated before saving.
    // We get the new key first.
    final newTransaksiKey = _dbRef.child('transaksi').push().key;
    if (newTransaksiKey == null) return;

    // Get the latest transaction to calculate the running total
    Query lastTransactionQuery = _dbRef.child('transaksi').orderByChild('tanggal').limitToLast(1);
    DataSnapshot lastTransactionSnapshot = await lastTransactionQuery.get();
    
    num lastSaldo = 0;
    if (lastTransactionSnapshot.exists && lastTransactionSnapshot.value != null) {
       final Map<dynamic, dynamic> values = lastTransactionSnapshot.value as Map;
       final lastTxData = Map<String, dynamic>.from(values.values.first);
       lastSaldo = lastTxData['saldo_setelah'] ?? 0;
    }

    final newSaldo = lastSaldo + transaksi.jumlah;

    final transaksiToSave = Transaksi(
      id: newTransaksiKey,
      tanggal: transaksi.tanggal,
      jumlah: transaksi.jumlah,
      tipe: transaksi.tipe,
      kategori: transaksi.kategori,
      keterangan: transaksi.keterangan,
      saldoSetelah: newSaldo,
      buktiUrl: transaksi.buktiUrl,
    );
    
    await _dbRef.child('transaksi').child(newTransaksiKey).set(transaksiToSave.toMap());
  }


  // PERBAIKAN LOGIKA: Fungsi bayarHutang dengan perhitungan saldo dinamis
  Future<void> bayarHutang({
    required String hutangId,
    required num jumlahBayar,
    required String keteranganPembayaran,
    required Hutang hutang,
  }) async {
    try {
      final newTransaksiKey = _dbRef.child('transaksi').push().key;
      final newHistoryKey =
          _dbRef.child('daftar_hutang/$hutangId/history_pembayaran').push().key;
      if (newTransaksiKey == null || newHistoryKey == null) return;

      // 1. Ambil saldo terakhir dari node 'saldo_utama'
      final saldoSnapshot = await _dbRef.child('saldo_utama').get();
      num saldoSaatIni = (saldoSnapshot.value ?? 0) as num;

      // 2. Tentukan detail transaksi dan hitung saldo baru
      final bool isMembayarHutang = hutang.tipe == 'hutang';
      final num jumlahUntukTransaksi =
          isMembayarHutang ? -jumlahBayar : jumlahBayar;
      final num saldoBaru = saldoSaatIni + jumlahUntukTransaksi;

      final Transaksi transaksiPembayaran = Transaksi(
        id: newTransaksiKey,
        tanggal: DateTime.now().millisecondsSinceEpoch,
        jumlah: jumlahUntukTransaksi,
        tipe: isMembayarHutang
            ? TipeTransaksi.pengeluaran
            : TipeTransaksi.pemasukan,
        kategori: isMembayarHutang
            ? KategoriPengeluaran.pembayaran_hutang.name
            : KategoriPemasukan.penerimaan_piutang.name,
        keterangan: 'Pembayaran ${hutang.nama}: $keteranganPembayaran',
        saldoSetelah: saldoBaru, // <-- PENTING: Nilai dinamis
      );

      // Sisa logika (history, sisa hutang) tetap sama
      final Map<String, dynamic> historyData = {/* ... */};
      final num sisaHutangBaru = hutang.totalHutang - jumlahBayar;

      // 3. Siapkan multi-path update
      Map<String, dynamic> updates = {};
      updates['/saldo_utama'] = saldoBaru; // <-- Update saldo utama
      updates['/transaksi/$newTransaksiKey'] = transaksiPembayaran.toMap();
      updates['/daftar_hutang/$hutangId/total_hutang'] = sisaHutangBaru;
      updates['/daftar_hutang/$hutangId/history_pembayaran/$newHistoryKey'] =
          historyData;

      await _dbRef.update(updates);
    } catch (e) {
      print("Error saat membayar hutang: $e");
    }
  }

  // READ Transaksi
  Stream<List<Transaksi>> getTransaksiStream() {
    return _dbRef.child('transaksi').onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>? ?? {};
      List<Transaksi> transaksiList = [];
      data.forEach((key, value) {
        transaksiList.add(Transaksi.fromMap(key, value));
      });
      // Urutkan dari yang paling baru
      transaksiList.sort((a, b) => b.tanggal.compareTo(a.tanggal));
      return transaksiList;
    });
  }

  // READ Hutang
  Stream<List<Hutang>> getDaftarHutangStream() {
    return _dbRef.child('daftar_hutang').onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>? ?? {};
      List<Hutang> hutangList = [];
      data.forEach((key, value) {
        hutangList.add(Hutang.fromMap(key, value));
      });
      return hutangList;
    });
  }

  // CREATE Transaksi

}