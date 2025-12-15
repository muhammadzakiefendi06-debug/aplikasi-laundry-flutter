import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/db_helper.dart';
import 'transaction_form_page.dart';
import '../utils/pdf_invoice.dart';
import 'package:printing/printing.dart';
import 'package:fl_chart/fl_chart.dart';

class MonthlyReportPage extends StatefulWidget {
  const MonthlyReportPage({super.key});

  @override
  State<MonthlyReportPage> createState() => _MonthlyReportPageState();
}

class _MonthlyReportPageState extends State<MonthlyReportPage> {
  List<Map<String, dynamic>> transaksi = [];
  DateTime? startDate;
  DateTime? endDate;

  bool _dataChanged = false;

  @override
  void initState() {
    super.initState();
    loadLast10();
  }

  Future<void> loadLast10() async {
    final list = await DBHelper.getAllTransaksi();
    if (!mounted) return;
    setState(() {
      transaksi = list.take(10).toList();
    });
  }

  Future<void> filterByRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2022),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      helpText: "Pilih Rentang Tanggal Rekap",
      saveText: "Pilih",
    );

    if (range == null) return;

    startDate = range.start;
    endDate = range.end;

    final all = await DBHelper.getAllTransaksi();

    if (!mounted) return;
    setState(() {
      transaksi = all.where((e) {
        final tgl = DateTime.tryParse(e['tanggal'] ?? "");
        if (tgl == null) return false;
        return tgl.isAfter(startDate!.subtract(const Duration(days: 1))) &&
            tgl.isBefore(endDate!.add(const Duration(days: 1)));
      }).toList();
    });
  }

  int get totalPendapatan {
    return transaksi.fold(
      0,
      (sum, e) => sum + (int.tryParse(e['total'].toString()) ?? 0),
    );
  }

  List<FlSpot> getLineChartData() {
    final Map<String, int> perHari = {};

    for (var row in transaksi) {
      final tgl = row["tanggal"].toString().substring(0, 10);
      final total = int.tryParse(row["total"].toString()) ?? 0;
      perHari[tgl] = (perHari[tgl] ?? 0) + total;
    }

    final entries = perHari.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    int index = 0;

    return entries.map((e) {
      final spot = FlSpot(index.toDouble(), e.value.toDouble());
      index++;
      return spot;
    }).toList();
  }

  double getDynamicMaxY() {
    if (transaksi.isEmpty) return 100000;
    final highest = transaksi
        .map((e) => int.tryParse(e['total'].toString()) ?? 0)
        .fold(0, (a, b) => a > b ? a : b);
    final rounded = ((highest / 100000).ceil() * 100000);
    return rounded. toDouble();
  }

  void editItem(Map<String, dynamic> item) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionFormPage(existing: item),
      ),
    );

    if (!mounted) return;
    if (result == true) {
      await loadLast10();
      _dataChanged = true;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Transaksi berhasil diperbarui")),
      );
    }
  }

  void deleteItem(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Hapus Transaksi"),
        content: const Text("Yakin ingin menghapus transaksi ini?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Hapus")),
        ],
      ),
    );

    if (ok == true) {
      await DBHelper.deleteTransaksi(id);
      if (!mounted) return;
      await loadLast10();
      _dataChanged = true;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Transaksi berhasil dihapus")),
      );
    }
  }

  Future<bool> _onWillPop() async {
    if (!mounted) return true;
    Navigator.pop(context, _dataChanged);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final List<String> tglList = transaksi
        .map((e) => e['tanggal'])
        .where((tgl) => tgl != null && tgl.toString().contains("-"))
        .map((tgl) => tgl.toString().substring(0, 10))
        .toSet()
        .toList()
      ..sort();

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          elevation: 1,
          backgroundColor: Colors.white,
          title: Row(
            children: [
              Image.asset("assets/washing.png", height: 28),
              const SizedBox(width: 10),
              Text("Rekapan Transaksi", style: TextStyle(color: Colors.blue.shade900)),
            ],
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: filterByRange,
                      child: const Text("Pilih Rentang Tanggal"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.lightBlue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text("Total Pendapatan:", style: TextStyle(fontSize: 16, color: Colors.blue.shade900)),
                    const Spacer(),
                    Text(
                      "Rp $totalPendapatan",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue.shade900),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (transaksi.isNotEmpty) ...[
                Container(
                  height: 250,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
                    ],
                  ),
                  child: LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: getDynamicMaxY(),
                      lineBarsData: [
                        LineChartBarData(
                          spots: getLineChartData(),
                          isCurved: true,
                          barWidth: 3,
                          color: Colors.blue,
                          dotData: FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: const Color.fromRGBO(33, 150, 243, 0.2),
                          ),
                        ),
                      ],
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) {
                              int index = value.toInt();
                              if (index >= tglList.length) return const SizedBox();
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(DateFormat("dd/MM").format(DateTime.parse(tglList[index])), style: const TextStyle(fontSize: 10)),
                              );
                            },
                          ),
                        ),
                      ),
                      gridData: FlGridData(show: true),
                      borderData: FlBorderData(show: false),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Expanded(
                child: transaksi.isEmpty
                    ? const Center(child: Text("Tidak ada transaksi"))
                    : ListView.builder(
                        itemCount: transaksi.length,
                        itemBuilder: (context, i) {
                          final item = transaksi[i];
                          return Card(
                            child: ListTile(
                              title: Text(item['nama']),
                              subtitle: Text("${item['layanan']} • Rp ${item['total']}"),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.picture_as_pdf, color: Colors.red.shade400),
                                    onPressed: () async {
                                      final bytes = await buildInvoicePdfBytes(item);
                                      if (!mounted) return;
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => Scaffold(
                                            appBar: AppBar(title: const Text('Preview Invoice')),
                                            body: PdfPreview(build: (format) async => bytes, allowPrinting: true, allowSharing: true),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.send, color: Colors.green),
                                    onPressed: () async {
                                      final file = await generateInvoicePDF(item);
                                      if (file == null) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('PDF dibuka/diunduh — bagikan manual')),
                                        );
                                        return;
                                      }
                                      await sendWhatsAppWithPDF(file, item["hp"] ?? "", item["nama"] ?? "Pelanggan");
                                    },
                                  ),
                                  IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => editItem(item)),
                                  IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteItem(item['id'])),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: (startDate == null || endDate == null) ? null : () => generateFullRekapPDF(transaksi, startDate!, endDate!),
          backgroundColor: (startDate == null || endDate == null) ? Colors.grey : Colors.lightBlue.shade400,
          label: const Text("Cetak Rekap"),
          icon: const Icon(Icons.print),
        ),
      ),
    );
  }
}
