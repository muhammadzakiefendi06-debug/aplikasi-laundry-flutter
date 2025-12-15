import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/db_helper.dart';
import 'transaction_form_page.dart';
import 'monthly_report_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int totalOrder = 0;
  int proses = 0;
  int selesai = 0;
  int pendapatanHariIni = 0;

  List<Map<String, dynamic>> todayTransaksi = [];
  List<Map<String, dynamic>> allTransaksi = [];
  List<Map<String, dynamic>> filteredTransaksi = [];

  final TextEditingController searchCtrl = TextEditingController();

  final NumberFormat _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _loadTodayData();
  }

  Future<void> _loadTodayData() async {
    allTransaksi = await DBHelper.getAllTransaksi();

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    todayTransaksi = allTransaksi.where((e) {
      return (e['tanggal'] ?? '').toString().startsWith(today);
    }).toList();

    totalOrder = todayTransaksi.length;
    proses = todayTransaksi.where((e) => (e['status'] ?? '').toString().toLowerCase() == 'proses').length;
    selesai = todayTransaksi.where((e) => (e['status'] ?? '').toString().toLowerCase() == 'selesai').length;

    pendapatanHariIni = todayTransaksi.fold(0, (sum, e) {
      final status = (e['status'] ?? '').toString().toLowerCase();
      if (status == 'selesai') {
        return sum + (int.tryParse(e['total'].toString()) ?? 0);
      }
      return sum;
    });

    filteredTransaksi = List<Map<String, dynamic>>.from(todayTransaksi);

    if (!mounted) return;
    setState(() {});
  }

  void search(String query) {
    final source = allTransaksi;

    if (query.isEmpty) {
      filteredTransaksi = List<Map<String, dynamic>>.from(todayTransaksi);
    } else {
      filteredTransaksi = source.where((e) {
        final nama = e['nama']?.toString().toLowerCase() ?? '';
        final layanan = e['layanan']?.toString().toLowerCase() ?? '';
        return nama.contains(query.toLowerCase()) || layanan.contains(query.toLowerCase());
      }).toList();
    }
    if (!mounted) return;
    setState(() {});
  }

  Widget _summaryCard(String title, IconData icon, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 3))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: Colors.blue.shade800),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.black54)),
        ],
      ),
    );
  }

  void openAddTransaction() async {
    final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const TransactionFormPage()));

    if (!mounted) return;
    if (result == true) {
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Sukses"),
          content: const Text("Transaksi berhasil ditambahkan!"),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK")),
          ],
        ),
      );
      await _loadTodayData();
    }
  }

  void editTransaction(Map<String, dynamic> item) async {
    final oldStatus = (item['status'] ?? '').toString().toLowerCase();

    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TransactionFormPage(existing: item)),
    );

    if (!mounted) return;
    if (result == true) {
      final updated = await DBHelper.getAllTransaksi();
      final updatedItem = updated.firstWhere((e) => e["id"] == item["id"], orElse: () => {});

      final newStatus = (updatedItem["status"] ?? "").toString().toLowerCase();

      if (oldStatus != "selesai" && newStatus == "selesai") {
        pendapatanHariIni += int.tryParse(updatedItem["total"].toString()) ?? 0;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Transaksi berhasil diperbarui")));

      await _loadTodayData();
    }
  }

  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Konfirmasi Logout"),
        content: const Text("Apakah Anda yakin ingin keluar?"),
        actions: [
          TextButton(child: const Text("Batal"), onPressed: () => Navigator.pop(context, false)),
          TextButton(child: const Text("Logout", style: TextStyle(color: Colors.red)), onPressed: () => Navigator.pop(context, true)),
        ],
      ),
    );

    if (confirm != true) return;

    final pref = await SharedPreferences.getInstance();
    await pref.remove("isLoggedIn");

    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, "/login", (route) => false);
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Image.asset("assets/washing.png", height: 30),
            const SizedBox(width: 10),
            const Text("Alki Laundry", style: TextStyle(color: Colors.blue, fontSize: 20, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.logout, color: Colors.red), onPressed: logout),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadTodayData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.2),
                children: [
                  _summaryCard("Total Order", Icons.list_alt, totalOrder.toString()),
                  _summaryCard("Diproses", Icons.refresh, proses.toString()),
                  _summaryCard("Selesai", Icons.check_circle, selesai.toString()),
                  _summaryCard("Pendapatan", Icons.payments, _rp.format(pendapatanHariIni)),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: searchCtrl,
                decoration: InputDecoration(hintText: "Cari transaksi...", prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                onChanged: search,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: openAddTransaction,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 3))]),
                        child: Column(
                          children: [
                            Icon(Icons.add_circle_outline, size: 50, color: Colors.blue.shade700),
                            const SizedBox(height: 10),
                            const Text("Tambah Transaksi"),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final changed = await Navigator.push<bool?>(context, MaterialPageRoute(builder: (_) => const MonthlyReportPage()));
                        if (!mounted) return;
                        if (changed == true) {
                          await _loadTodayData();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 3))]),
                        child: Column(
                          children: [
                            Icon(Icons.bar_chart, size: 50, color: Colors.blue.shade700),
                            const SizedBox(height: 10),
                            const Text("Rekapan"),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),
              Text(searchCtrl.text.isEmpty ? "Transaksi Hari Ini" : "Hasil Pencarian", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
              const SizedBox(height: 12),
              ...filteredTransaksi.map((item) {
                return Card(
                  child: ListTile(
                    title: Text(item['nama']),
                    subtitle: Text(item['layanan']),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_rp.format(int.tryParse(item['total'].toString()) ?? 0)),
                        const SizedBox(width: 8),
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => editTransaction(item)),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
