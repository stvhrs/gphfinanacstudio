
enum TipeTransaksi {
  pemasukan,
  pengeluaran,
}

enum KategoriPemasukan {
  transaksi_buku,
  transaksi_jasa,
  penerimaan_piutang,
}

// ... (Enum TipeTransaksi & KategoriPemasukan tidak berubah) ...

enum KategoriPengeluaran {
  // Kategori yang sudah ada:
  operasional,
  gaji_karyawan, // Diubah namanya agar lebih spesifik
  pembayaran_hutang,

  // Kategori baru ditambahkan:
  biaya_cetak_buku,
  komisi_sales,
  biaya_pengiriman,
  pengadaan_fasilitas, // Dianggap sebagai Aset, tapi tetap pengeluaran kas

  // Anda bisa tambahkan kategori lain dari saran sebelumnya jika perlu,
  // seperti 'biaya_pemasaran', 'biaya_freelancer', dll.
}
// lib/models/transaksi_model.dart

// Impor enum jika berada di file terpisah
// import 'enums.dart';

// lib/hutang/model_transaksi.dart

class Transaksi {
  final String id;
  final int tanggal;
  final num jumlah;
  final TipeTransaksi tipe;
  final String kategori;
  final String keterangan;
  final num saldoSetelah;
  final String? buktiUrl; // <-- ADD THIS LINE

  Transaksi({
    required this.id,
    required this.tanggal,
    required this.jumlah,
    required this.tipe,
    required this.kategori,
    required this.keterangan,
    required this.saldoSetelah,
    this.buktiUrl, // <-- ADD THIS
  });

  factory Transaksi.fromMap(String id, Map<dynamic, dynamic> map) {
    return Transaksi(
      id: id,
      tanggal: map['tanggal'] ?? 0,
      jumlah: map['jumlah'] ?? 0,
      tipe: TipeTransaksi.values.firstWhere(
        (e) => e.name == map['tipe'],
        orElse: () => TipeTransaksi.pengeluaran
      ),
      kategori: map['kategori'] ?? '',
      keterangan: map['keterangan'] ?? '',
      saldoSetelah: map['saldo_setelah'] ?? 0,
      buktiUrl: map['buktiUrl'], // <-- ADD THIS
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'tanggal': tanggal,
      'jumlah': jumlah,
      'tipe': tipe.name,
      'kategori': kategori,
      'keterangan': keterangan,
      'saldo_setelah': saldoSetelah,
      'buktiUrl': buktiUrl, // <-- ADD THIS
    };
  }
}

// ... (Hutang and HistoryPembayaran classes remain unchanged)

class HistoryPembayaran {
  final String id;
  final int tanggal;
  final num jumlahBayar;
  final String keterangan;

  HistoryPembayaran({
    required this.id,
    required this.tanggal,
    required this.jumlahBayar,
    required this.keterangan,
  });

  factory HistoryPembayaran.fromMap(String id, Map<dynamic, dynamic> map) {
    return HistoryPembayaran(
      id: id,
      tanggal: map['tanggal'] ?? 0,
      jumlahBayar: map['jumlah_bayar'] ?? 0,
      keterangan: map['keterangan'] ?? '',
    );
  }
}

class Hutang {
  final String id;
  final String nama;
  final num totalHutang;
  final String tipe;
  final String catatan;
  final List<HistoryPembayaran> historyPembayaran;

  Hutang({
    required this.id,
    required this.nama,
    required this.totalHutang,
    required this.tipe,
    required this.catatan,
    required this.historyPembayaran,
  });

  factory Hutang.fromMap(String id, Map<dynamic, dynamic> map) {
    var historyList = <HistoryPembayaran>[];
    if (map['history_pembayaran'] != null) {
      final historyMap = map['history_pembayaran'] as Map<dynamic, dynamic>;
      historyMap.forEach((key, value) {
        historyList.add(HistoryPembayaran.fromMap(key, value));
      });
    }

    return Hutang(
      id: id,
      nama: map['nama'] ?? '',
      totalHutang: map['total_hutang'] ?? 0,
      tipe: map['tipe'] ?? '',
      catatan: map['catatan'] ?? '',
      historyPembayaran: historyList,
    );
  }
}