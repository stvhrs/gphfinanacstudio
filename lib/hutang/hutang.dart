// ... (kode yang sudah ada)
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:gphfinance/hutang/firebase_service.dart';
import 'package:gphfinance/hutang/model_transaksi.dart';
import 'package:intl/intl.dart';



class HutangPage extends StatefulWidget {
  const HutangPage({super.key});

  @override
  State<HutangPage> createState() => _HutangPageState();
}

class _HutangPageState extends State<HutangPage> {
  final FirebaseService _firebaseService = FirebaseService();
  final currencyFormatter =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final dateFormatter = DateFormat('dd MMM yyyy, HH:mm');
  DateTime? _startDate;
  DateTime? _endDate;
  final Set<TipeTransaksi> _selectedTipe = {};
  final Set<String> _selectedKategori = {}; // Di dalam class _HutangPageState

  void _showTambahHutangDialog() {
    final formKey = GlobalKey<FormState>();
    final namaController = TextEditingController();
    final jumlahController = TextEditingController();
    final catatanController = TextEditingController();

// Gunakan Set untuk multi-select pada chip

// --- END STATE UNTUK FILTER ---
    String tipeHutang = 'piutang'; // Default: orang lain berhutang pada kita

    showDialog(
      context: context,
      builder: (ctx) {
        // Gunakan StatefulWidgetBuilder agar bisa update state dropdown di dalam dialog
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tambah Data Hutang'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: namaController,
                      decoration:
                          const InputDecoration(labelText: 'Nama Orang/Toko'),
                      validator: (v) =>
                          v!.isEmpty ? 'Nama tidak boleh kosong' : null,
                    ),
                    TextFormField(
                      controller: jumlahController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Jumlah', prefixText: 'Rp '),
                      validator: (v) => v!.isEmpty || num.tryParse(v) == null
                          ? 'Masukkan jumlah valid'
                          : null,
                    ),
                    DropdownButtonFormField<String>(
                      value: tipeHutang,
                      items: const [
                        DropdownMenuItem(
                            value: 'piutang',
                            child: Text('Orang Lain Berhutang (Piutang)')),
                        DropdownMenuItem(
                            value: 'hutang', child: Text('Kita Berhutang')),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          tipeHutang = value!;
                        });
                      },
                      decoration: const InputDecoration(labelText: 'Tipe'),
                    ),
                    TextFormField(
                      controller: catatanController,
                      decoration: const InputDecoration(
                          labelText: 'Catatan (Opsional)'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Batal')),
                ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      final hutangBaru = Hutang(
                        id: '',
                        nama: namaController.text,
                        totalHutang: num.parse(jumlahController.text),
                        tipe: tipeHutang,
                        catatan: catatanController.text,
                        historyPembayaran: [],
                      );
                      _firebaseService.tambahHutang(hutangBaru);
                      Navigator.of(ctx).pop();
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Keuangan'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Daftar Hutang & Piutang",
                      style: Theme.of(context).textTheme.titleLarge),
                  // TOMBOL BARU: Tambah Hutang
                  IconButton(
                    icon: const Icon(Icons.person_add_alt_1),
                    onPressed: _showTambahHutangDialog,
                    tooltip: "Tambah Hutang Baru",
                  ),
                ],
              ),

              const SizedBox(height: 8),
              _buildHutangList(), // Widget baru untuk daftar hutang
              const SizedBox(height: 24),
              // --- Batas Tambahan ---
            ],
          ),
        ),
      ),
    );
  }
// Di dalam cla

  // --- WIDGET BARU: Menampilkan Daftar Hutang ---
  Widget _buildHutangList() {
    return StreamBuilder<List<Hutang>>(
      stream: _firebaseService.getDaftarHutangStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('Tidak ada data hutang/piutang.'));
        }

        final hutangList = snapshot.data!;

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: hutangList.length,
          itemBuilder: (context, index) {
            final hutang = hutangList[index];
            final isHutangKita = hutang.tipe == 'hutang';

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                leading: Icon(
                  isHutangKita
                      ? Icons.file_upload_outlined
                      : Icons.file_download_outlined,
                  color: isHutangKita
                      ? Colors.red.shade700
                      : Colors.green.shade700,
                  size: 36,
                ),
                title: Text(hutang.nama,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  "${isHutangKita ? 'HUTANG KITA' : 'PIUTANG'}\nSisa: ${currencyFormatter.format(hutang.totalHutang)}",
                ),
                trailing: ElevatedButton(
                  onPressed: hutang.totalHutang > 0
                      ? () {
                          _showBayarHutangDialog(hutang);
                        }
                      : null, // Disable tombol jika sudah lunas
                  child: Text(isHutangKita ? "Bayar" : "Terima"),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- DIALOG BARU: Untuk proses pembayaran hutang ---
  void _showBayarHutangDialog(Hutang hutang) {
    final TextEditingController jumlahController = TextEditingController();
    final TextEditingController keteranganController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Bayar Hutang: ${hutang.nama}"),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  "Sisa hutang saat ini: ${currencyFormatter.format(hutang.totalHutang)}"),
              const SizedBox(height: 16),
              TextFormField(
                controller: jumlahController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Jumlah Bayar',
                  prefixText: 'Rp ',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Jumlah tidak boleh kosong';
                  }
                  final jumlah = num.tryParse(value);
                  if (jumlah == null || jumlah <= 0) {
                    return 'Masukkan angka yang valid';
                  }
                  if (jumlah > hutang.totalHutang) {
                    return 'Pembayaran melebihi sisa hutang';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: keteranganController,
                decoration: const InputDecoration(labelText: 'Keterangan'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Keterangan tidak boleh kosong';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final jumlahBayar = num.parse(jumlahController.text);
                final keterangan = keteranganController.text;

                _firebaseService.bayarHutang(
                  hutangId: hutang.id,
                  jumlahBayar: jumlahBayar,
                  keteranganPembayaran: keterangan,
                  hutang: hutang,
                );

                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Pembayaran berhasil dicatat!')),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}
