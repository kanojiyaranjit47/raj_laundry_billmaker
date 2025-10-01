import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RAJ Laundry - Bill Maker',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: InvoiceHome(),
    );
  }
}

class InvoiceHome extends StatefulWidget {
  @override
  _InvoiceHomeState createState() => _InvoiceHomeState();
}

class _InvoiceHomeState extends State<InvoiceHome> {
  final _customerCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  List<InvoiceItem> items = [];
  final _itemName = TextEditingController();
  final _qty = TextEditingController();
  final _rate = TextEditingController();
  double paid = 0.0;
  final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  double get total => items.fold(0, (sum, item) => sum + item.amount);

  void _addItem() {
    if (_itemName.text.trim().isEmpty) return;
    final q = double.tryParse(_qty.text) ?? 1;
    final r = double.tryParse(_rate.text) ?? 0;
    setState(() {
      items.add(InvoiceItem(name: _itemName.text, qty: q, rate: r));
      _itemName.clear();
      _qty.clear();
      _rate.clear();
    });
  }

  Future<void> _generatePdfAndShare() async {
    final pdf = pw.Document();
    final id = Uuid().v4().split('-').first;
    final date = DateFormat('dd-MM-yyyy').format(DateTime.now());

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (context) => [
        pw.Header(level: 0, child: pw.Text('RAJ Laundry & Dry Cleaner', style: pw.TextStyle(fontSize: 24))),
        pw.Text('Address: Your Address Here'),
        pw.SizedBox(height: 8),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('Invoice No: $id'),
          pw.Text('Date: $date'),
        ]),
        pw.SizedBox(height: 12),
        pw.Text('Customer: ${_customerCtrl.text}'),
        pw.Text('Mobile: ${_mobileCtrl.text}'),
        pw.SizedBox(height: 12),
        pw.Table.fromTextArray(
          headers: ['Item', 'Qty', 'Rate', 'Amount'],
          data: items.map((e) => [e.name, e.qty.toString(), e.rate.toStringAsFixed(2), e.amount.toStringAsFixed(2)]).toList(),
        ),
        pw.Divider(),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.end, children: [
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('Total: ${total.toStringAsFixed(2)}'),
            pw.Text('Paid: ${paid.toStringAsFixed(2)}'),
            pw.Text('Due: ${(total - paid).toStringAsFixed(2)}'),
          ])
        ])
      ],
    ));

    final bytes = await pdf.save();
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/invoice_$id.pdf');
    await file.writeAsBytes(bytes);
    await Printing.sharePdf(bytes: bytes, filename: 'invoice_$id.pdf');
  }

  Future<void> _printPdf() async {
    final pdf = pw.Document();
    final id = Uuid().v4().split('-').first;
    final date = DateFormat('dd-MM-yyyy').format(DateTime.now());
    pdf.addPage(pw.Page(build: (context) => pw.Column(children: [
      pw.Text('RAJ Laundry & Dry Cleaner', style: pw.TextStyle(fontSize: 20)),
      pw.Text('Invoice: $id    Date: $date'),
      pw.Text('Customer: ${_customerCtrl.text}'),
      pw.Table.fromTextArray(headers: ['Item', 'Qty', 'Amt'], data: items.map((e) => [e.name, e.qty.toString(), e.amount.toStringAsFixed(2)]).toList()),
      pw.Divider(),
      pw.Text('Total: ${total.toStringAsFixed(2)}')
    ])));
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Bill Maker - RAJ Laundry')),
      body: Padding(
        padding: EdgeInsets.all(12),
        child: Column(children: [
          TextField(controller: _customerCtrl, decoration: InputDecoration(labelText: 'Customer Name')),
          TextField(controller: _mobileCtrl, decoration: InputDecoration(labelText: 'Mobile')),
          SizedBox(height: 10),
          Row(children: [
            Expanded(child: TextField(controller: _itemName, decoration: InputDecoration(hintText: 'Item'))),
            SizedBox(width: 8),
            Container(width: 70, child: TextField(controller: _qty, decoration: InputDecoration(hintText: 'Qty'), keyboardType: TextInputType.number)),
            SizedBox(width: 8),
            Container(width: 90, child: TextField(controller: _rate, decoration: InputDecoration(hintText: 'Rate'), keyboardType: TextInputType.number)),
            IconButton(icon: Icon(Icons.add_circle), color: Colors.green, onPressed: _addItem)
          ]),
          SizedBox(height: 10),
          Expanded(child: ListView(children: items.map((it) => ListTile(title: Text(it.name), subtitle: Text('Qty: ${it.qty}  Rate: ${it.rate}'), trailing: Text(currency.format(it.amount)))).toList())),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Total: ${currency.format(total)}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Row(children: [
              SizedBox(width: 120, child: TextField(decoration: InputDecoration(hintText: 'Paid'), keyboardType: TextInputType.number, onChanged: (v)=> setState(()=>paid = double.tryParse(v) ?? 0))),
              SizedBox(width: 8),
              ElevatedButton(onPressed: _generatePdfAndShare, child: Text('Save & Share PDF')),
              SizedBox(width: 8),
              ElevatedButton(onPressed: _printPdf, child: Text('Print'))
            ])
          ])
        ])
      )
    );
  }
}

class InvoiceItem {
  String name;
  double qty;
  double rate;
  InvoiceItem({required this.name, required this.qty, required this.rate});
  double get amount => qty * rate;
}
