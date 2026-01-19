import 'package:flutter/material.dart';
import 'package:gphfinance/hutang/firebase_service.dart';
import 'package:gphfinance/hutang/hutang.dart'; // jika tidak dipakai, boleh dihapus
import 'package:gphfinance/hutang/model_transaksi.dart';
import 'package:gphfinance/mutasi/mutasi_bulanan.dart'; // jika tidak dipakai, boleh dihapus
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

class MutasiPage extends StatefulWidget {
  const MutasiPage({super.key});

  @override
  State<MutasiPage> createState() => _MutasiPageState();
}

class _MutasiPageState extends State<MutasiPage> {
  final FirebaseService _firebaseService = FirebaseService();
  final currencyFormatter =
      NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0);
  final rpcurrencyFormatter =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final numberFormatter = NumberFormat("#,##0", "id_ID");
  final dateFormatter = DateFormat('dd MMM yyyy, HH:mm');

  // Filter state
  DateTime? _startDate;
  DateTime? _endDate;
  final Set<TipeTransaksi> _selectedTipe = {};
  final Set<String> _selectedKategori = {};

  // Paginasi manual (untuk info halaman; DataTable di bawah tidak pakai paginated bawaan)
  int _currentPage = 0;
  final int _rowsPerPage = 10; // untuk info teks saja

  bool _isFilterActive() {
    return _startDate != null ||
        _endDate != null ||
        _selectedTipe.isNotEmpty ||
        _selectedKategori.isNotEmpty;
  }

  Future<void> _launchURL(String urlString) async {
    final Uri uri = Uri.parse(urlString);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tidak dapat membuka URL: $urlString'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFilterSection(),
            const SizedBox(height: 8),
            _buildTransaksiList(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showTambahTransaksiDialog,
        label: const Text('Transaksi Baru'),
        icon: const Icon(Icons.add),
      ),
    );
  }

  // ========================= FILTER SECTION =========================
  Widget _buildFilterSection() {
    final chipTheme = Theme.of(context).chipTheme.copyWith(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        );

    Widget buildCategoryChips(List<Enum> categories) {
      return Theme(
        data: Theme.of(context).copyWith(chipTheme: chipTheme),
        child: Wrap(
          spacing: 8.0,
          runSpacing: 6.0,
          children: categories.map((kategori) {
            return FilterChip(
              label: Text(kategori.name.replaceAll('_', ' ')),
              selected: _selectedKategori.contains(kategori.name),
              onSelected: (isSelected) {
                setState(() {
                  if (isSelected) {
                    _selectedKategori.add(kategori.name);
                  } else {
                    _selectedKategori.remove(kategori.name);
                  }
                  _currentPage = 0;
                });
              },
            );
          }).toList(),
        ),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        title: const Text(
          "Filter Transaksi",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: const Icon(Icons.filter_list),
        trailing: _isFilterActive()
            ? const Icon(Icons.circle, color: Colors.blue, size: 12)
            : null,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // -- Rentang tanggal + Reset --
                Row(
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(
                        _startDate == null
                            ? 'Pilih Rentang Tanggal'
                            : '${DateFormat('d/M/y').format(_startDate!)} - ${DateFormat('d/M/y').format(_endDate!)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      onPressed: () async {
                        final pickedRange = await showDateRangePicker(
                          context: context,
                          initialDateRange: _startDate != null && _endDate != null
                              ? DateTimeRange(start: _startDate!, end: _endDate!)
                              : null,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (pickedRange != null) {
                          setState(() {
                            _startDate = pickedRange.start;
                            _endDate = DateTime(
                              pickedRange.end.year,
                              pickedRange.end.month,
                              pickedRange.end.day,
                              23,
                              59,
                              59,
                            );
                            _currentPage = 0;
                          });
                        }
                      },
                    ),
                    const SizedBox(width: 25),
                    if (_isFilterActive())
                      ElevatedButton.icon(
                        label: const Row(
                          children: [
                            Text("Reset Filter  ", style: TextStyle(color: Colors.white)),
                            Icon(Icons.refresh, color: Colors.white),
                          ],
                        ),
                        onPressed: () {
                          setState(() {
                            _startDate = null;
                            _endDate = null;
                            _selectedTipe.clear();
                            _selectedKategori.clear();
                            _currentPage = 0;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text("Tipe:", style: TextStyle(fontWeight: FontWeight.w500)),
                Theme(
                  data: Theme.of(context).copyWith(chipTheme: chipTheme),
                  child: Wrap(
                    spacing: 8.0,
                    children: TipeTransaksi.values.map((tipe) {
                      return FilterChip(
                        label: Text(tipe.name),
                        selected: _selectedTipe.contains(tipe),
                        onSelected: (isSelected) {
                          setState(() {
                            if (isSelected) {
                              _selectedTipe.add(tipe);
                            } else {
                              _selectedTipe.remove(tipe);
                            }
                            _currentPage = 0;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),

                if (_selectedTipe.isEmpty ||
                    _selectedTipe.contains(TipeTransaksi.pemasukan))
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Kategori Pemasukan:",
                          style: TextStyle(fontWeight: FontWeight.w500)),
                      buildCategoryChips(KategoriPemasukan.values),
                      const SizedBox(height: 10),
                    ],
                  ),
                if (_selectedTipe.isEmpty ||
                    _selectedTipe.contains(TipeTransaksi.pengeluaran))
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Kategori Pengeluaran:",
                          style: TextStyle(fontWeight: FontWeight.w500)),
                      buildCategoryChips(KategoriPengeluaran.values),
                    ],
                  ),
              ],
            ),
          )
        ],
      ),
    );
  }

  // ========================= LIST (DATATABLE RESPONSIF) =========================
  Widget _buildTransaksiList() {
    return StreamBuilder<List<Transaksi>>(
      stream: _firebaseService.getTransaksiStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Center(child: Text('Belum ada transaksi.')),
            ),
          );
        }

        final semuaTransaksi = snapshot.data!;
        final filteredTransaksi = semuaTransaksi.where((tx) {
          final tgl = DateTime.fromMillisecondsSinceEpoch(tx.tanggal);
          return (_startDate == null || !tgl.isBefore(_startDate!)) &&
              (_endDate == null || !tgl.isAfter(_endDate!)) &&
              (_selectedTipe.isEmpty || _selectedTipe.contains(tx.tipe)) &&
              (_selectedKategori.isEmpty || _selectedKategori.contains(tx.kategori));
        }).toList();

        final totalPages = (filteredTransaksi.length / _rowsPerPage).ceil();
        if (_currentPage >= totalPages && totalPages > 0) {
          _currentPage = totalPages - 1;
        }

        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _buildSaldoHeader(),
              if (_isFilterActive() && filteredTransaksi.isNotEmpty)
                _buildRekapitulasiCard(filteredTransaksi),

              // ==== DataTable responsif: kolom melebar di desktop, scroll di HP ====
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 1100;

                  // min width tabel: desktop mengikuti kontainer, mobile tetap lebar agar bisa scroll
                  final double tableMinWidth = isWide ? constraints.maxWidth : 1100;

                  // Lebar minimal kolom (desktop / mobile)
                  // [Tanggal, Jenis, Keterangan, Nominal, Saldo, Aksi]
                  final widthsDesktop = [120.0, 220.0, 480.0, 180.0, 180.0, 160.0];
                  final widthsMobile  = [110.0, 180.0, 420.0, 160.0, 160.0, 140.0];
                  final colW = isWide ? widthsDesktop : widthsMobile;

                  Widget wrapCell(Widget child, double w, {bool right = false}) {
                    return SizedBox(
                      width: w,
                      child: right
                          ? Align(alignment: Alignment.centerRight, child: child)
                          : child,
                    );
                  }

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: tableMinWidth),
                      child: DataTable(
                        columnSpacing: isWide ? 28 : 20,
                        headingRowColor: MaterialStateProperty.all(Colors.grey.shade100),
                        columns: const [
                          DataColumn(label: Text('Tanggal')),
                          DataColumn(label: Text('Jenis Transaksi')),
                          DataColumn(label: Text('Keterangan')),
                          DataColumn(numeric: true, label: Text('Nominal')),
                          DataColumn(numeric: true, label: Text('Saldo Akhir')),
                          DataColumn(label: Row(
                            children: [SizedBox(width: 60,),
                              Text('Aksi'),
                            ],
                          )),
                        ],
                        rows: filteredTransaksi.map((tx) {
                          final isPemasukan = tx.tipe == TipeTransaksi.pemasukan;
                          return DataRow(
                            cells: [
                              // Tanggal
                              DataCell(
                                wrapCell(
                                  Text(DateFormat('d/M/y').format(
                                    DateTime.fromMillisecondsSinceEpoch(tx.tanggal),
                                  )),
                                  colW[0],
                                ),
                              ),
                              // Jenis
                              DataCell(
                                wrapCell(
                                  Row(
                                    children: [
                                      Icon(
                                        isPemasukan
                                            ? Icons.arrow_downward
                                            : Icons.arrow_upward,
                                        color: isPemasukan ? Colors.green : Colors.red,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          tx.kategori.replaceAll('_', ' '),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  colW[1],
                                ),
                              ),
                              // Keterangan
                              DataCell(
                                wrapCell(
                                  Text(tx.keterangan, overflow: TextOverflow.ellipsis),
                                  colW[2],
                                ),
                              ),
                              // Nominal (kanan)
                              DataCell(
                                wrapCell(
                                  Text(rpcurrencyFormatter.format(tx.jumlah)),
                                  colW[3],
                                  right: true,
                                ),
                              ),
                              // Saldo Akhir (kanan)
                              DataCell(
                                wrapCell(
                                  Text(rpcurrencyFormatter.format(tx.saldoSetelah)),
                                  colW[4],
                                  right: true,
                                ),
                              ),
                              // Aksi
                              DataCell(
                                wrapCell(
                                  Wrap(
                                    spacing: 16,
                                    crossAxisAlignment: WrapCrossAlignment.center,alignment: WrapAlignment.end,
                                    children: [
                                      if (tx.buktiUrl != null && tx.buktiUrl!.isNotEmpty)
                                        IconButton(
                                          icon: const Icon(Icons.receipt_long,
                                              color: Colors.teal, size: 20),
                                          onPressed: () => _launchURL(tx.buktiUrl!),
                                          tooltip: 'Lihat Bukti',
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      IconButton(
                                        icon: const Icon(Icons.edit,
                                            color: Colors.blue, size: 20),
                                        onPressed: () => _showTambahTransaksiDialog(
                                            transaksiToEdit: tx),
                                        tooltip: 'Edit',
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red, size: 20),
                                        onPressed: () => _showDeleteConfirmDialog(tx.id),
                                        tooltip: 'Hapus',
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                    ],
                                  ),
                                  colW[5],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),

              // Info halaman sederhana (opsional)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                child: Text(
                  "Total entri: ${filteredTransaksi.length} • Per halaman (UI): $_rowsPerPage"
                  "${(filteredTransaksi.isNotEmpty) ? " • Hal. ${_currentPage + 1} dari ${(filteredTransaksi.length / _rowsPerPage).ceil()}" : ""}",
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ========================= SALDO HEADER =========================
  Widget _buildSaldoHeader() {
    return Container(
      color: Colors.indigo.withOpacity(0.1),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("Saldo Utama Saat Ini",
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
          StreamBuilder<num>(
            stream: _firebaseService.getSaldoStream(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Text(
                  "Rp 0",
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
                );
              }
              return Text(
                rpcurrencyFormatter.format(snapshot.data ?? 0),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.indigo,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ========================= REKAP FILTER =========================
  Widget _buildRekapitulasiCard(List<Transaksi> filteredTransaksi) {
    final totalPemasukan = filteredTransaksi
        .where((tx) => tx.tipe == TipeTransaksi.pemasukan)
        .fold<num>(0, (sum, item) => sum + item.jumlah);

    final totalPengeluaran = filteredTransaksi
        .where((tx) => tx.tipe == TipeTransaksi.pengeluaran)
        .fold<num>(0, (sum, item) => sum + item.jumlah.abs());

    final Map<String, num> rekapPemasukanPerKategori = {};
    for (var kategori in KategoriPemasukan.values) {
      final totalKategori = filteredTransaksi
          .where((tx) => tx.kategori == kategori.name)
          .fold<num>(0, (sum, item) => sum + item.jumlah);
      if (totalKategori > 0) {
        rekapPemasukanPerKategori[kategori.name] = totalKategori;
      }
    }

    final Map<String, num> rekapPengeluaranPerKategori = {};
    for (var kategori in KategoriPengeluaran.values) {
      final totalKategori = filteredTransaksi
          .where((tx) => tx.kategori == kategori.name)
          .fold<num>(0, (sum, item) => sum + item.jumlah.abs());
      if (totalKategori > 0) {
        rekapPengeluaranPerKategori[kategori.name] = totalKategori;
      }
    }

    return Card(
      color: Colors.indigo.shade50,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Rekapitulasi Filter",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(height: 20),

            // Pemasukan
            rekapRow("Total Pemasukan", totalPemasukan, Colors.green.shade700, isTotal: true),
            ...rekapPemasukanPerKategori.entries.map((e) => rekapRow(
                  "• ${e.key.replaceAll('_', ' ')}",
                  e.value,
                  Colors.green.shade700,
                  isSubItem: true,
                )),

            const SizedBox(height: 10),

            // Pengeluaran
            rekapRow("Total Pengeluaran", totalPengeluaran, Colors.red.shade700, isTotal: true),
            ...rekapPengeluaranPerKategori.entries.map((e) => rekapRow(
                  "• ${e.key.replaceAll('_', ' ')}",
                  e.value,
                  Colors.red.shade700,
                  isSubItem: true,
                )),
          ],
        ),
      ),
    );
  }

  Widget rekapRow(String label, num value, Color color,
      {bool isTotal = false, bool isSubItem = false}) {
    return Padding(
      padding: EdgeInsets.only(left: isSubItem ? 16.0 : 16, top: 4, bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 35,
            child: Text(
              label.substring(0, 1).toUpperCase() + label.substring(1),
              style: TextStyle(
                  fontSize: isTotal ? 16 : 15,
                  fontWeight: isTotal ? FontWeight.bold : FontWeight.normal),
            ),
          ),
          const Expanded(child: Text("Rp", textAlign: TextAlign.end)),
          Expanded(
            flex: 4,
            child: Text(
              currencyFormatter.format(value),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: isTotal ? 16 : 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ========================= DIALOG TAMBAH/EDIT =========================
  void _showTambahTransaksiDialog({Transaksi? transaksiToEdit}) {
    final bool isEditMode = transaksiToEdit != null;
    final formKey = GlobalKey<FormState>();

    final jumlahController = TextEditingController(
        text: isEditMode ? transaksiToEdit!.jumlah.abs().toString() : '');
    final keteranganController =
        TextEditingController(text: isEditMode ? transaksiToEdit!.keterangan : '');

    TipeTransaksi selectedTipe =
        isEditMode ? transaksiToEdit!.tipe : TipeTransaksi.pemasukan;
    String selectedKategori =
        isEditMode ? transaksiToEdit!.kategori : KategoriPemasukan.transaksi_buku.name;
    DateTime selectedDate = isEditMode
        ? DateTime.fromMillisecondsSinceEpoch(transaksiToEdit!.tanggal)
        : DateTime.now();

    PlatformFile? pickedFile;
    String? existingBuktiUrl = isEditMode ? transaksiToEdit!.buktiUrl : null;
    bool isUploading = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Widget buildCategoryChips() {
              final List<Enum> categories = selectedTipe == TipeTransaksi.pemasukan
                  ? KategoriPemasukan.values
                  : KategoriPengeluaran.values;
              return Wrap(
                spacing: 8.0,
                children: categories.map((kategori) {
                  return ChoiceChip(
                    label: Text(kategori.name.replaceAll('_', ' ')),
                    selected: selectedKategori == kategori.name,
                    onSelected: (isSelected) {
                      if (isSelected) {
                        setDialogState(() => selectedKategori = kategori.name);
                      }
                    },
                    selectedColor: Colors.indigo.shade100,
                    checkmarkColor: Colors.indigo,
                  );
                }).toList(),
              );
            }

            return AlertDialog(
              title: Text(isEditMode ? 'Edit Transaksi' : 'Tambah Transaksi'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        readOnly: true,
                        controller: TextEditingController(
                          text: DateFormat('EEEE, d MMM yyyy').format(selectedDate),
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Tanggal Transaksi',
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        onTap: () async {
                          final pickedDate = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (pickedDate != null) {
                            setDialogState(() => selectedDate = pickedDate);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: jumlahController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah',
                          prefixText: 'Rp ',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                          final n = num.tryParse(v.replaceAll('.', '').replaceAll(',', ''));
                          if (n == null) return 'Format angka tidak valid';
                          if (n <= 0) return 'Jumlah harus > 0';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: keteranganController,
                        decoration: const InputDecoration(
                          labelText: 'Keterangan',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                      ),
                      const SizedBox(height: 20),

                      const Text('Tipe Transaksi',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ChoiceChip(
                            label: const Text('Pemasukan'),
                            selected: selectedTipe == TipeTransaksi.pemasukan,
                            onSelected: (isSelected) {
                              if (isSelected) {
                                setDialogState(() {
                                  selectedTipe = TipeTransaksi.pemasukan;
                                  selectedKategori =
                                      KategoriPemasukan.transaksi_buku.name;
                                });
                              }
                            },
                            avatar: const Icon(Icons.arrow_downward, color: Colors.green),
                            selectedColor: Colors.green.shade100,
                          ),
                          ChoiceChip(
                            label: const Text('Pengeluaran'),
                            selected: selectedTipe == TipeTransaksi.pengeluaran,
                            onSelected: (isSelected) {
                              if (isSelected) {
                                setDialogState(() {
                                  selectedTipe = TipeTransaksi.pengeluaran;
                                  selectedKategori =
                                      KategoriPengeluaran.operasional.name;
                                });
                              }
                            },
                            avatar: const Icon(Icons.arrow_upward, color: Colors.red),
                            selectedColor: Colors.red.shade100,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      const Text('Kategori',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      buildCategoryChips(),
                      const SizedBox(height: 16),

                      const Text('Bukti Transaksi (Opsional)',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            icon: const Icon(Icons.upload_file),
                            label: const Text('Pilih File'),
                            onPressed: () async {
                              final result = await FilePicker.platform.pickFiles();
                              if (result != null) {
                                setDialogState(() {
                                  pickedFile = result.files.first;
                                });
                              }
                            },
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: pickedFile != null
                                ? Text(pickedFile!.name, overflow: TextOverflow.ellipsis)
                                : (existingBuktiUrl != null
                                    ? const Text('1 file terlampir',
                                        style: TextStyle(color: Colors.grey))
                                    : const Text('Belum ada file',
                                        style: TextStyle(color: Colors.grey))),
                          ),
                        ],
                      ),
                      if (isUploading)
                        const Padding(
                          padding: EdgeInsets.only(top: 16.0),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Batal')),
                ElevatedButton(
                  onPressed: isUploading
                      ? null
                      : () async {
                          if (formKey.currentState!.validate()) {
                            setDialogState(() => isUploading = true);

                            String? finalBuktiUrl = existingBuktiUrl;
                            if (pickedFile != null) {
                              final fileName =
                                  '${DateTime.now().millisecondsSinceEpoch}_${pickedFile!.name}';
                              finalBuktiUrl = await _firebaseService.uploadBukti(
                                pickedFile!.bytes!,
                                fileName,
                              );
                            }

                            num jumlah = num.parse(
                                jumlahController.text.replaceAll('.', '').replaceAll(',', ''));
                            if (selectedTipe == TipeTransaksi.pengeluaran) {
                              jumlah = -jumlah.abs();
                            }

                            final transaksiBaru = Transaksi(
                              id: isEditMode ? transaksiToEdit!.id : '',
                              tanggal: selectedDate.millisecondsSinceEpoch,
                              jumlah: jumlah,
                              tipe: selectedTipe,
                              kategori: selectedKategori,
                              keterangan: keteranganController.text,
                              saldoSetelah: isEditMode ? transaksiToEdit!.saldoSetelah : 0,
                              buktiUrl: finalBuktiUrl,
                            );

                            if (isEditMode) {
                              await _firebaseService.updateTransaksi(
                                  transaksiToEdit!.id, transaksiBaru);
                            } else {
                              await _firebaseService.tambahTransaksi(transaksiBaru);
                            }

                            setDialogState(() => isUploading = false);
                            if (context.mounted) Navigator.of(ctx).pop();
                          }
                        },
                  child: Text(isEditMode ? 'Simpan Perubahan' : 'Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ========================= DIALOG HAPUS =========================
  void _showDeleteConfirmDialog(String transaksiId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: const Text(
            'Apakah Anda yakin ingin menghapus transaksi ini? Saldo akan dihitung ulang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              _firebaseService.hapusTransaksi(transaksiId);
              Navigator.of(ctx).pop();
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}
