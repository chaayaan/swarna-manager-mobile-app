import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/formatters.dart';
import '../models/meta.dart';
import '../models/order.dart';
import '../models/payment.dart';
import '../models/sale.dart';
import '../models/shop.dart';

/// One row of the memo's items table.
class InvoiceLine {
  final String name;
  final String? karat;
  final int? quantity;
  final String weight;
  final double pricePerVori;
  final double goldPrice;
  final double makingCharge;
  final double lineTotal;

  const InvoiceLine({
    required this.name,
    this.karat,
    this.quantity,
    required this.weight,
    required this.pricePerVori,
    required this.goldPrice,
    required this.makingCharge,
    required this.lineTotal,
  });
}

/// Everything the memo needs, independent of order / sale.
class InvoiceData {
  final String title;
  final String number;
  final String date;
  final List<MapEntry<String, String>> extra;
  final String customerName;
  final String? phone;
  final String? address;
  final List<InvoiceLine> lines;
  final double subtotal;
  final double making;
  final double discount;
  final double total;
  final double paid;
  final double due;
  final List<Payment> payments;
  final String? note;
  final bool showQty;

  const InvoiceData({
    required this.title,
    required this.number,
    required this.date,
    this.extra = const [],
    required this.customerName,
    this.phone,
    this.address,
    required this.lines,
    required this.subtotal,
    required this.making,
    required this.discount,
    required this.total,
    required this.paid,
    required this.due,
    this.payments = const [],
    this.note,
    this.showQty = false,
  });

  factory InvoiceData.fromOrder(Order o) => InvoiceData(
        title: 'ORDER MEMO',
        number: o.displayNo,
        date: Fmt.date(o.createdAt),
        extra: [
          MapEntry('Delivery', Fmt.date(o.deliveryDate)),
          MapEntry('Status', Fmt.capitalize(o.status)),
        ],
        customerName: o.customerName,
        phone: o.phone,
        address: o.address,
        lines: [
          for (final i in o.items)
            InvoiceLine(
              name: i.ornamentName,
              karat: i.karat,
              weight: i.weight.text,
              pricePerVori: i.pricePerVori,
              goldPrice: i.goldPrice,
              makingCharge: i.makingCharge,
              lineTotal: i.lineTotal,
            ),
        ],
        subtotal: o.subtotal,
        making: o.makingCharge,
        discount: o.discount,
        total: o.totalAmount,
        paid: o.paidAmount,
        due: o.due,
        payments: o.payments,
        note: o.note,
      );

  factory InvoiceData.fromSale(Sale s) => InvoiceData(
        title: 'SALES MEMO',
        number: s.displayNo,
        date: Fmt.date(s.saleDate ?? s.createdAt),
        extra: [MapEntry('Payment', Fmt.capitalize(s.status))],
        customerName: s.displayName,
        phone: s.phone,
        lines: [
          for (final i in s.items)
            InvoiceLine(
              name: i.ornamentName,
              karat: i.karat,
              quantity: i.quantity,
              weight: i.weight.text,
              pricePerVori: i.pricePerVori,
              goldPrice: i.goldPrice,
              makingCharge: i.makingCharge,
              lineTotal: i.lineTotal,
            ),
        ],
        subtotal: s.subtotal,
        making: s.makingCharge,
        discount: s.discount,
        total: s.totalAmount,
        paid: s.paidAmount,
        due: s.due,
        payments: s.payments,
        note: s.note,
        showQty: true,
      );
}

/// Builds the memo PDF and prints / shares it.
class InvoicePdf {
  InvoicePdf._();

  static const _accent = PdfColor.fromInt(0xFFF2675A);
  static const _light = PdfColor.fromInt(0xFFFDEDEB);
  static const _grey = PdfColor.fromInt(0xFF6B6B6B);

  static Future<void> printOrShare(InvoiceData data, Shop? shop, Meta meta,
      {bool share = false}) async {
    final bytes = await build(data, shop, meta);
    final name = '${data.title.toLowerCase().replaceAll(' ', '_')}_${data.number.replaceAll('#', '')}.pdf';
    if (share) {
      await Printing.sharePdf(bytes: bytes, filename: name);
    } else {
      await Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
    }
  }

  static Future<Uint8List> build(InvoiceData d, Shop? shop, Meta meta) async {
    // Fonts with the ৳ glyph; fall back to "Tk" when offline.
    pw.ThemeData theme;
    var currency = '৳';
    try {
      final base = await PdfGoogleFonts.notoSansRegular();
      final bold = await PdfGoogleFonts.notoSansBold();
      final bn = await PdfGoogleFonts.notoSansBengaliRegular();
      final bnBold = await PdfGoogleFonts.notoSansBengaliBold();
      theme = pw.ThemeData.withFont(base: base, bold: bold, fontFallback: [bn, bnBold]);
    } catch (_) {
      theme = pw.ThemeData.base();
      currency = 'Tk';
    }

    pw.ImageProvider? logo;
    final logoUrl = shop?.shopLogoUrl;
    if (logoUrl != null && logoUrl.isNotEmpty) {
      try {
        logo = await networkImage(logoUrl);
      } catch (_) {
        logo = null;
      }
    }

    final fmt = NumberFormat('#,##,##0.00', 'en');
    String money(double v) => '$currency ${fmt.format(v)}';

    final doc = pw.Document(title: '${d.title} ${d.number}', author: shop?.shopName);
    doc.addPage(
      pw.MultiPage(
        theme: theme,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (ctx) => ctx.pageNumber == 1 ? _header(shop, logo) : pw.SizedBox(),
        footer: (ctx) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: _grey)),
        ),
        build: (ctx) => [
          pw.SizedBox(height: 12),
          _titleBar(d),
          pw.SizedBox(height: 12),
          _parties(d),
          pw.SizedBox(height: 14),
          _itemsTable(d, money),
          pw.SizedBox(height: 12),
          _totals(d, money),
          if (d.payments.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _payments(d, money, meta),
          ],
          if (d.note != null && d.note!.trim().isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('Note: ${d.note}', style: const pw.TextStyle(fontSize: 9)),
          ],
          if (shop != null && shop.invoiceTermsList.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text('Terms & conditions',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            for (var i = 0; i < shop.invoiceTermsList.length; i++)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 2),
                child: pw.Text('${i + 1}. ${shop.invoiceTermsList[i]}',
                    style: const pw.TextStyle(fontSize: 8.5, color: _grey)),
              ),
          ],
          pw.SizedBox(height: 40),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _signature('Customer signature'),
              _signature('Authorised signature'),
            ],
          ),
        ],
      ),
    );
    return doc.save();
  }

  static pw.Widget _header(Shop? shop, pw.ImageProvider? logo) {
    final contact = <String>[
      if (shop?.contactPhone != null) 'Phone: ${shop!.contactPhone}',
      if (shop?.contactWhatsapp != null) 'WhatsApp: ${shop!.contactWhatsapp}',
      if (shop?.contactEmail != null) shop!.contactEmail!,
      if (shop?.shopWebsite != null) shop!.shopWebsite!,
    ];
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _accent, width: 2))),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logo != null)
            pw.Container(
              width: 60,
              height: 60,
              margin: const pw.EdgeInsets.only(right: 12),
              child: pw.Image(logo, fit: pw.BoxFit.contain),
            ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(shop?.shopName ?? 'Jewellery Shop',
                    style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: _accent)),
                if (shop?.shopTagline != null)
                  pw.Text(shop!.shopTagline!,
                      style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic, color: _grey)),
                if (shop?.shopAddress != null)
                  pw.Text(shop!.shopAddress!, style: const pw.TextStyle(fontSize: 9)),
                if (contact.isNotEmpty)
                  pw.Text(contact.join('  |  '), style: const pw.TextStyle(fontSize: 8.5, color: _grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _titleBar(InvoiceData d) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: const pw.BoxDecoration(color: _light),
      child: pw.Row(
        children: [
          pw.Text(d.title, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.Spacer(),
          pw.Text('No: ${d.number}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(width: 16),
          pw.Text('Date: ${d.date}'),
        ],
      ),
    );
  }

  static pw.Widget _parties(InvoiceData d) {
    const label = pw.TextStyle(fontSize: 9, color: _grey);
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Bill to', style: label),
              pw.Text(d.customerName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              if (d.phone != null) pw.Text(d.phone!, style: const pw.TextStyle(fontSize: 9)),
              if (d.address != null) pw.Text(d.address!, style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            for (final e in d.extra)
              pw.Text('${e.key}: ${e.value}', style: const pw.TextStyle(fontSize: 9)),
          ],
        ),
      ],
    );
  }

  static pw.Widget _itemsTable(InvoiceData d, String Function(double) money) {
    final headers = [
      '#',
      'Item',
      if (d.showQty) 'Qty',
      'Weight',
      'Rate / Vori',
      'Gold price',
      'Making',
      'Total',
    ];
    final rows = <List<String>>[
      for (var i = 0; i < d.lines.length; i++)
        [
          '${i + 1}',
          d.lines[i].karat == null ? d.lines[i].name : '${d.lines[i].name} (${d.lines[i].karat})',
          if (d.showQty) '${d.lines[i].quantity ?? 1}',
          d.lines[i].weight,
          money(d.lines[i].pricePerVori),
          money(d.lines[i].goldPrice),
          money(d.lines[i].makingCharge),
          money(d.lines[i].lineTotal),
        ],
    ];
    final right = <int, pw.Alignment>{};
    for (var c = headers.length - 4; c < headers.length; c++) {
      right[c] = pw.Alignment.centerRight;
    }
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: _accent),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      cellAlignments: {0: pw.Alignment.center, ...right},
      headerAlignments: {0: pw.Alignment.center, ...right},
      oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF8F8F8)),
      border: null,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      columnWidths: {
        0: const pw.FixedColumnWidth(18),
        1: const pw.FlexColumnWidth(2.2),
        if (d.showQty) 2: const pw.FixedColumnWidth(26),
      },
    );
  }

  static pw.Widget _totals(InvoiceData d, String Function(double) money) {
    pw.Widget row(String label, String value, {bool bold = false, PdfColor? color}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(children: [
            pw.Expanded(
                child: pw.Text(label,
                    style: pw.TextStyle(fontSize: 9.5, fontWeight: bold ? pw.FontWeight.bold : null))),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: bold ? 11 : 9.5,
                    fontWeight: bold ? pw.FontWeight.bold : null,
                    color: color)),
          ]),
        );
    return pw.Row(children: [
      pw.Spacer(),
      pw.Container(
        width: 230,
        child: pw.Column(children: [
          row('Gold price (subtotal)', money(d.subtotal)),
          row('Making charge', money(d.making)),
          if (d.discount > 0) row('Discount', '- ${money(d.discount)}'),
          pw.Divider(color: _accent, thickness: 1),
          row('Total', money(d.total), bold: true),
          row('Paid', money(d.paid), color: PdfColors.green800),
          row('Due', money(d.due), bold: true, color: d.due > 0 ? PdfColors.red800 : PdfColors.green800),
        ]),
      ),
    ]);
  }

  static pw.Widget _payments(InvoiceData d, String Function(double) money, Meta meta) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Payments', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.TableHelper.fromTextArray(
          headers: ['Date', 'Method', 'Amount'],
          data: [
            for (final p in d.payments)
              [Fmt.date(p.payDate ?? p.createdAt), meta.payMethodLabel(p.payMethod), money(p.amount)],
          ],
          headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
          headerDecoration: const pw.BoxDecoration(color: _light),
          cellStyle: const pw.TextStyle(fontSize: 8.5),
          cellAlignments: {2: pw.Alignment.centerRight},
          headerAlignments: {2: pw.Alignment.centerRight},
          border: null,
          cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        ),
      ],
    );
  }

  static pw.Widget _signature(String label) => pw.Column(children: [
        pw.Container(width: 140, height: 0.8, color: _grey),
        pw.SizedBox(height: 4),
        pw.Text(label, style: const pw.TextStyle(fontSize: 8.5, color: _grey)),
      ]);
}
