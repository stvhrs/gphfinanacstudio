import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:gphfinance/create%20invoice/create_invoices.dart';
import 'package:gphfinance/create%20invoice/pdf/preview_pdf.dart';
import 'package:gphfinance/helper/rupiah_format.dart';
import 'package:gphfinance/invoice_detail.dart';
import 'package:gphfinance/main.dart'; // Assuming isMobile is defined here
import 'package:gphfinance/model.dart';
import 'package:gphfinance/provider/provider_stream_inovices.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class InvoicesTableStream extends StatefulWidget {
  const InvoicesTableStream({super.key});

  @override
  _InvoicesTableStreamState createState() => _InvoicesTableStreamState();
}

class _InvoicesTableStreamState extends State<InvoicesTableStream> {
  final DatabaseReference _dbRef =
      FirebaseDatabase.instance.ref().child("invoices");

  // State for Pagination
  final int _rowsPerPage = 20;
  int _currentPage = 0;

  // State for Filtering
  DateTime? _startDate;
  DateTime? _endDate;
  final TextEditingController _searchController = TextEditingController();

  // Local cache for invoice data
  List<Invoice> _allInvoices = [];

  // This function is now only called when the "Apply" button is pressed.
  void _applyFilters() {
    setState(() {
      _currentPage = 0; // Reset to the first page whenever filters are applied
    });
  }

  /// Selects a date range but does NOT apply the filter immediately.
  Future<void> _selectDateRange(BuildContext context) async {
    final pickedRange = await showDateRangePicker(
      context: context,
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedRange != null) {
      // We only call setState to update the UI of the button itself.
      // The main filter logic is not triggered here.
      setState(() {
        _startDate = pickedRange.start;
        _endDate = DateTime(pickedRange.end.year, pickedRange.end.month,
            pickedRange.end.day, 23, 59, 59);
      });
    }
  }

  /// Clears all active filters and resets the view.
  void _clearFilters() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _searchController.clear();
      _currentPage = 0;
    });
  }

  /// Deletes an invoice from Firebase after user confirmation.
  Future<void> _deleteInvoice(Invoice invoice) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Invoice'),
        content: Text(
            'Are you sure you want to delete the invoice for "${invoice.recipient}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _dbRef.child(invoice.id).remove();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invoice deleted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        // No need to call setState, StreamBuilder will handle the update
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete invoice: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            if (!isMobile)
              Consumer<ProviderStreamInovices>(
                builder: (context, provider, child) {
                  // This widget builds the summary cards at the top
                  return Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _buildSummaryCard(
                          'Total Sales',
                          Rupiah.toStringFormated(provider.totalSales),
                          Colors.green,
                        ),
                        _buildSummaryCard(
                          'Total HPP',
                          Rupiah.toStringFormated(provider.totalCost),
                          Colors.blue,
                        ),
                        _buildSummaryCard(
                          'Total Komisi',
                          Rupiah.toStringFormated(provider.totalkomisi),
                          Colors.blue,
                        ),
                        _buildSummaryCard(
                          'Total Profit',
                          Rupiah.toStringFormated(provider.totalNetProfit),
                          Colors.purple,
                        ),
                        _buildSummaryCard(
                          'Paid',
                          Rupiah.toStringFormated(provider.totalPaid),
                          Colors.teal,
                        ),
                        _buildSummaryCard(
                          'Unpaid',
                          Rupiah.toStringFormated(provider.totalUnpaid),
                          Colors.orange,
                        ),
                        _buildSummaryCard(
                          'Invoices',
                          '${provider.invoices.length} items',
                          Colors.indigo,
                        ),
                        _buildSummaryCard(
                          'Paid Invoices',
                          '${provider.paidInvoicesCount}',
                          Colors.green,
                        ),
                        _buildSummaryCard(
                          'Unpaid Invoices',
                          '${provider.unpaidInvoicesCount}',
                          Colors.red,
                        ),
                      ],
                    ),
                  );
                },
              ),
            const Divider(),
            // --- Filter UI Section ---
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today),
                    onPressed: () => _selectDateRange(context),
                    label: Text(_startDate == null
                        ? 'Select Date Range'
                        : '${DateFormat('dd-MM-yy').format(_startDate!)} to ${DateFormat('dd-MM-yy').format(_endDate!)}'),
                  ),
                  SizedBox(
                    width: 300,
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Cari berdasarkan Alamat / Sekolah',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text('Apply Filters'),
                    onPressed:
                        _applyFilters, // Apply filters only when this button is clicked
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white),
                  ),
                  if (_startDate != null ||
                      _endDate != null ||
                      _searchController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.blue),
                      tooltip: 'Clear Filters',
                      onPressed: _clearFilters,
                    ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: StreamBuilder(
                stream: _dbRef.orderByKey().onValue,
                builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                  if (snapshot.hasError)
                    return Center(child: Text("Error: ${snapshot.error}"));
                  if (snapshot.connectionState == ConnectionState.waiting)
                    return const Center(child: CircularProgressIndicator());
                  if (!snapshot.hasData ||
                      snapshot.data!.snapshot.value == null)
                    return const Center(child: Text("No invoices found"));

                  Map<dynamic, dynamic> invoicesMap =
                      snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                  _allInvoices = invoicesMap.entries.map((entry) {
                    final Map<dynamic, dynamic> data =
                        Map<dynamic, dynamic>.from(entry.value);
                    return Invoice.fromJson(data);
                  }).toList();
                  _allInvoices.sort((a, b) => b.id.compareTo(a.id));

                  // Apply filters to the master list
                  final List<Invoice> filteredInvoices =
                      _allInvoices.where((invoice) {
                    final invoiceDate = invoice.date;
                    final matchesDate = (_startDate == null ||
                            !invoiceDate.isBefore(_startDate!)) &&
                        (_endDate == null || !invoiceDate.isAfter(_endDate!));

                    final searchTerm = _searchController.text.toLowerCase();
                    final matchesSearch =
                        invoice.recipient.toLowerCase().contains(searchTerm) ||
                            invoice.school.toLowerCase().contains(searchTerm) ||
                            invoice.address.toLowerCase().contains(searchTerm);

                    return matchesDate && matchesSearch;
                  }).toList();

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      context
                          .read<ProviderStreamInovices>()
                          .setInvoices(filteredInvoices);
                    }
                  });

                  final totalPages =
                      (filteredInvoices.length / _rowsPerPage).ceil();
                  final startIndex = _currentPage * _rowsPerPage;
                  final endIndex = startIndex + _rowsPerPage;
                  final currentPageInvoices = filteredInvoices.sublist(
                    startIndex,
                    endIndex > filteredInvoices.length
                        ? filteredInvoices.length
                        : endIndex,
                  );

                  return Column(
                    children: [
                      _buildPaginationControls(
                          totalPages, filteredInvoices.length),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            child: DataTable(
                              headingRowColor: MaterialStateColor.resolveWith(
                                  (states) => Colors.grey.shade200),
                              border:
                                  TableBorder.all(color: Colors.grey.shade300),
                              columns: const [
                                DataColumn(label: Text("No")),
                                DataColumn(label: Text("Date")),
                                DataColumn(label: Text("Recipient")),
                                DataColumn(label: Text("School")),
                                DataColumn(label: Text("Books"), numeric: true),
                                DataColumn(label: Text("Total"), numeric: true),
                                DataColumn(
                                    label: Text("DownPayment"), numeric: true),
                                DataColumn(label: Text("Actions")),
                              ],
                              rows: [
                                ...currentPageInvoices
                                    .asMap()
                                    .entries
                                    .map((entry) {
                                  final index = entry.key;
                                  final invoice = entry.value;
                                  final globalIndex = startIndex + index + 1;
                                  final formattedDate = DateFormat('dd-MM-yyyy')
                                      .format(invoice.date);

                                  return DataRow(cells: [
                                    DataCell(Text(globalIndex.toString())),
                                    DataCell(Text(formattedDate)),
                                    DataCell(
                                      ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(maxWidth: 150),
                                        child: Text(invoice.recipient,
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                    ),
                                    DataCell(
                                      ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(maxWidth: 150),
                                        child: Text(invoice.school,
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                    ),
                                    DataCell(
                                        Text(invoice.totalBooks.toString())),
                                    DataCell(
                                      Text(
                                        Rupiah.toStringFormated(
                                            invoice.total.toDouble()),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        Rupiah.toStringFormated(
                                            invoice.downPayment),
                                        style: TextStyle(
                                            color: invoice.downPayment > 0
                                                ? Colors.green
                                                : Colors.grey),
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.visibility,
                                                size: 18),
                                            onPressed: () =>
                                                _showInvoiceDetails(invoice),
                                            tooltip: 'View Details',
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.edit,
                                                size: 18, color: Colors.blue),
                                            onPressed: () =>
                                                _editInvoice(invoice),
                                            tooltip: 'Edit Invoice',
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete,
                                                size: 18, color: Colors.red),
                                            onPressed: () =>
                                                _deleteInvoice(invoice),
                                            tooltip: 'Delete Invoice',
                                          ),
                                          InvoicePreviewButton(
                                              invoice: invoice),
                                        ],
                                      ),
                                    ),
                                  ]);
                                }),
                              ],
                            ),
                          ),
                        ),
                      ),
                      _buildPaginationInfo(totalPages, filteredInvoices.length),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showInvoiceDetails(Invoice invoice) {
    showDialog(
      context: context,
      builder: (context) => InvoiceDetailsDialog(invoice: invoice),
    );
  }

  Widget _buildPaginationControls(int totalPages, int totalItems) {
    if (totalPages <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.first_page),
            onPressed: _currentPage > 0
                ? () => setState(() => _currentPage = 0)
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed:
                _currentPage > 0 ? () => setState(() => _currentPage--) : null,
          ),
          Text('Page ${_currentPage + 1} of $totalPages'),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: _currentPage < totalPages - 1
                ? () => setState(() => _currentPage++)
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.last_page),
            onPressed: _currentPage < totalPages - 1
                ? () => setState(() => _currentPage = totalPages - 1)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationInfo(int totalPages, int totalItems) {
    if (totalItems == 0) return const SizedBox.shrink();
    final startIndex = _currentPage * _rowsPerPage + 1;
    final endIndex = (_currentPage + 1) * _rowsPerPage;
    final actualEndIndex = endIndex > totalItems ? totalItems : endIndex;

    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.grey.shade100,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
              'Showing $startIndex to $actualEndIndex of $totalItems invoices'),
          Text('Page ${_currentPage + 1} of $totalPages'),
        ],
      ),
    );
  }

  void _editInvoice(Invoice invoice) {
    context.read<Invoice>().updateFromInvoice(invoice);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(
          title: Text("Edit Invoice"),
        ),
        body:  Center(child: InoviceForm(update: true)),
      ),
    ));
  }
}

Widget _buildSummaryCard(String title, String value, Color color) {
  return Card(
    elevation: 2,
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
                fontSize: 12, color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    ),
  );
}
