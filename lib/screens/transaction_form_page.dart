import 'package:flutter/material.dart';
import '../database/db_helper.dart';

class _Item {
  String layanan;
  double qty;
  int harga;
  String deskripsi;

  late TextEditingController qtyC;
  late TextEditingController hargaC;

  double get total => qty * harga;

  _Item({
    required this.layanan,
    required this.qty,
    required this.harga,
    this.deskripsi = "",
  }) {
    qtyC = TextEditingController(text: qty == 0 ? "" : qty.toString());
    hargaC = TextEditingController(text: harga.toString());
  }
}

class TransactionFormPage extends StatefulWidget {
  final Map<String, dynamic>? existing;

  const TransactionFormPage({super.key, this.existing});

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final TextEditingController nama = TextEditingController();
  final TextEditingController hp = TextEditingController();

  String status = "Proses";

  final Map<String, int> hargaLayanan = {
    'Cuci Gosok': 6000,
    'Cuci Saja': 4000,
    'Setrika Saja': 4000,
    'Express 3 Jam': 13000,
    'Express 6 Jam': 10000,
    'Express 12 Jam': 9000,
    'Bed Cover Kecil': 20000,
    'Bed Cover Menengah': 35000,
    'Bed Cover King/Jumbo': 40000,
    'Selimut Kecil': 10000,
    'Selimut Menengah': 15000,
    'Selimut Besar': 20000,
    'Sprei Set Kecil': 12000,
    'Sprei Set Besar': 18000,
    'Sprei Besar Saja': 15000,
    'Sprei Kecil Saja': 12000,
    'Tas': 15000,
    'Boneka': 0,
  };

  bool isSatuan(String item) =>
      item.contains("Bed Cover") ||
      item.contains("Selimut") ||
      item.contains("Sprei") ||
      item == "Tas" ||
      item == "Boneka";

  final List<_Item> items = [];
  double grandTotal = 0;

  @override
  void initState() {
    super.initState();

    if (widget.existing != null) {
      final e = widget.existing!;
      nama.text = e['nama'] ?? "";
      hp.text = e['hp'] ?? "";
      status = e['status'] ?? "Proses";

      final layananList = (e['layanan'] ?? "").toString().split("|");
      final qtyList = (e['berat'] ?? "").toString().split("|");
      final hargaList = (e['harga'] ?? "").toString().split("|");
      final descList = (e['deskripsi'] ?? "").toString().split("|");

      for (int i = 0; i < layananList.length; i++) {
        final qty = double.tryParse(qtyList[i].replaceAll(",", ".")) ?? 0;
        final harga = int.tryParse(hargaList[i]) ?? 0;

        items.add(
          _Item(
            layanan: layananList[i],
            qty: qty,
            harga: harga,
            deskripsi: i < descList.length ? descList[i] : "",
          ),
        );
      }
    } else {
      final s = hargaLayanan.keys.first;
      final item = _Item(
        layanan: s,
        qty: isSatuan(s) ? 1 : 0,
        harga: hargaLayanan[s]!,
      );
      items.add(item);
    }

    _calculateTotal();
  }

  void _calculateTotal() {
    grandTotal = 0;
    for (var it in items) {
      grandTotal += it.total;
    }
    setState(() {});
  }

  void _addItem() {
    final s = hargaLayanan.keys.first;
    final item = _Item(
      layanan: s,
      qty: isSatuan(s) ? 1 : 0,
      harga: hargaLayanan[s]!,
    );
    items.add(item);
    _calculateTotal();
  }

  void _removeItem(int i) {
    items.removeAt(i);
    _calculateTotal();
  }

  Future<void> simpan() async {
    if (nama.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Nama wajib diisi")));
      return;
    }

    if (hp.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Nomor HP wajib diisi")));
      return;
    }

    if (items.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Minimal 1 layanan")));
      return;
    }

    for (var it in items) {
      if (it.qty <= 0) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Qty / Berat tidak boleh 0")));
        return;
      }
    }

    final data = {
      'nama': nama.text.trim(),
      'hp': hp.text.trim(),
      'layanan': items.map((e) => e.layanan).join("|"),
      'berat': items.map((e) => e.qty.toString()).join("|"),
      'harga': items.map((e) => e.harga.toString()).join("|"),
      'deskripsi': items.map((e) => e.deskripsi).join("|"),
      'total': grandTotal.round(),
      'status': status,
      'tanggal': DateTime.now().toIso8601String(),
    };

    if (widget.existing == null) {
      await DBHelper.insertTransaksi(data);
    } else {
      await DBHelper.updateTransaksi(widget.existing!['id'], data);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    nama.dispose();
    hp.dispose();
    for (var it in items) {
      it.qtyC.dispose();
      it.hargaC.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? "Edit Transaksi" : "Tambah Transaksi"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: nama,
              decoration: const InputDecoration(labelText: "Nama Pelanggan"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: hp,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: "Nomor HP Pelanggan"),
            ),
            const SizedBox(height: 20),
            ListView.builder(
              itemCount: items.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, i) {
                final it = items[i];

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: it.layanan,
                              decoration: const InputDecoration(labelText: "Jenis Layanan"),
                              items: hargaLayanan.keys
                                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                                  .toList(),
                              onChanged: (v) {
                                if (v == null) return;

                                setState(() {
                                  it.layanan = v;
                                  it.harga = (v == "Boneka") ? 0 : hargaLayanan[v]!;
                                  it.hargaC.text = it.harga.toString();

                                  if (isSatuan(v)) {
                                    if (it.qty == 0) it.qty = 1;
                                    it.qtyC.text = it.qty.toInt().toString();
                                  } else {
                                    if (it.qty == 0) it.qty = 0;
                                    it.qtyC.text = it.qty.toString();
                                  }

                                  _calculateTotal();
                                });
                              },
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _removeItem(i),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: it.qtyC,
                              keyboardType: isSatuan(it.layanan)
                                  ? TextInputType.number
                                  : const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                labelText: isSatuan(it.layanan) ? "Jumlah (pcs)" : "Berat (kg)",
                              ),
                              onChanged: (v) {
                                if (isSatuan(it.layanan)) {
                                  it.qty = (int.tryParse(v) ?? 0).toDouble();
                                  it.qtyC.text = it.qty.toInt().toString();
                                } else {
                                  it.qty = double.tryParse(v.replaceAll(",", ".")) ?? 0;
                                }
                                _calculateTotal();
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: it.hargaC,
                              enabled: it.layanan == "Boneka",
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: "Harga / unit"),
                              onChanged: (v) {
                                it.harga = int.tryParse(v) ?? it.harga;
                                _calculateTotal();
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: it.deskripsi,
                        decoration: const InputDecoration(labelText: "Deskripsi (opsional)"),
                        onChanged: (v) => it.deskripsi = v,
                      ),
                    ],
                  ),
                );
              },
            ),
            ElevatedButton.icon(
              onPressed: _addItem,
              icon: const Icon(Icons.add),
              label: const Text("Tambah Layanan"),
            ),
            const SizedBox(height: 20),
            Text(
              "Grand Total: Rp ${grandTotal.toStringAsFixed(0)}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField(
              value: status,
              decoration: const InputDecoration(labelText: "Status"),
              items: ['Proses', 'Selesai'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => status = v!),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: simpan,
                child: Text(isEdit ? "SIMPAN PERUBAHAN" : "SIMPAN TRANSAKSI"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
