import 'package:flutter/material.dart';
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/screens/saling_pinjam/pinjam_utils.dart';
import 'package:salink_mobile/services/saling_pinjam_service.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

/// Form "Pinjamkan Barang Anda" (dan "Edit Barang"), disamakan dengan tambah_barang.html di web.
/// Pop dengan nilai `true` kalau berhasil disimpan.
class SalingPinjamFormPage extends StatefulWidget {
  final BorrowItem? itemToEdit;

  const SalingPinjamFormPage({super.key, this.itemToEdit});

  @override
  State<SalingPinjamFormPage> createState() => _SalingPinjamFormPageState();
}

class _SalingPinjamFormPageState extends State<SalingPinjamFormPage> {
  final _formKey = GlobalKey<FormState>();
  final SalingPinjamService _service = SalingPinjamService();

  late final TextEditingController _name;
  late final TextEditingController _location;
  late final TextEditingController _maxDays;
  late final TextEditingController _deposit;
  late final TextEditingController _imageUrl;
  late final TextEditingController _description;

  String _category = 'OTHER';
  String _condition = 'GOOD';
  bool _saving = false;
  String? _formError;
  Map<String, String> _serverErrors = {};

  bool get _isEdit => widget.itemToEdit != null;

  @override
  void initState() {
    super.initState();
    final item = widget.itemToEdit;
    _name = TextEditingController(text: item?.name ?? '');
    _location = TextEditingController(text: item?.pickupLocation ?? 'Perpustakaan Pusat UI');
    _maxDays = TextEditingController(text: '${item?.maxDurationDays ?? 7}');
    _deposit = TextEditingController(
      text: item == null ? '0' : '${int.tryParse(item.depositFee.split('.').first) ?? 0}',
    );
    _imageUrl = TextEditingController(text: item?.imageUrl ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _category = item?.category ?? 'OTHER';
    _condition = item?.condition ?? 'GOOD';
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _maxDays.dispose();
    _deposit.dispose();
    _imageUrl.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _formError = null;
      _serverErrors = {};
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final payload = <String, dynamic>{
      'name': _name.text.trim(),
      'category': _category,
      'condition': _condition,
      'pickup_location': _location.text.trim(),
      'max_duration_days': int.parse(_maxDays.text.trim()),
      'deposit_fee': int.parse(_deposit.text.trim().isEmpty ? '0' : _deposit.text.trim()),
      'image_url': _imageUrl.text.trim(),
      'description': _description.text.trim(),
    };

    final res = _isEdit
        ? await _service.updateItem(widget.itemToEdit!.id, payload)
        : await _service.createItem(payload);

    if (!mounted) return;

    if (res['success'] == true) {
      showPinjamSnack(
        context,
        res['message']?.toString() ??
            (_isEdit ? 'Perubahan barang disimpan.' : 'Barang berhasil didaftarkan untuk dipinjamkan!'),
      );
      Navigator.pop(context, true);
      return;
    }

    final errors = <String, String>{};
    final raw = res['errors'];
    if (raw is Map) {
      raw.forEach((key, value) {
        errors[key.toString()] = value is List && value.isNotEmpty ? value.first.toString() : value.toString();
      });
    }
    setState(() {
      _saving = false;
      _serverErrors = errors;
      _formError = res['message']?.toString();
    });
  }

  InputDecoration _decoration(String hint, {String? field, String? prefix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13, color: SaLinkColors.brown.withValues(alpha: 0.4)),
      prefixText: prefix,
      prefixStyle: anton(14),
      errorText: field == null ? null : _serverErrors[field],
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE6D9B5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE6D9B5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SaLinkColors.orange, width: 1.6),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(text, style: anton(13)),
      );

  Widget _dropdown(
    String value,
    List<Map<String, String>> options,
    ValueChanged<String> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6D9B5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          dropdownColor: SaLinkColors.creamLight,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: SaLinkColors.brown),
          items: options
              .map((o) => DropdownMenuItem(
                    value: o['value'],
                    child: Text(o['label']!, overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Bagian ini wajib diisi.' : null;

  @override
  Widget build(BuildContext context) {
    final previewUrl = _imageUrl.text.trim();

    return Scaffold(
      backgroundColor: SaLinkColors.cream,
      appBar: AppBar(
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
        title: Text('SaLink - Pinjam', style: anton(22, color: SaLinkColors.yellow, spacing: 1.2)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context, false),
              child: Text('← Kembali ke jadwal pinjam',
                  style: anton(12, color: SaLinkColors.orange)),
            ),
            const SizedBox(height: 10),
            Text(_isEdit ? 'Edit Barang' : 'Pinjamkan Barang Anda', style: anton(30, spacing: 0.5)),
            const SizedBox(height: 4),
            Text(
              _isEdit
                  ? 'Perubahan langsung terlihat di daftar Barang.'
                  : 'Setelah disimpan, barang kamu langsung muncul di daftar Barang dan bisa diajukan untuk dipinjam.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: SaLinkColors.brown.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: SaLinkColors.creamLight,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: SizedBox(
                        width: 150,
                        height: 150,
                        child: previewUrl.isEmpty
                            ? Container(
                                decoration: BoxDecoration(
                                  color: SaLinkColors.brown,
                                  borderRadius: BorderRadius.circular(32),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Foto akan\ntampil di sini',
                                  textAlign: TextAlign.center,
                                  style: anton(12, color: SaLinkColors.cream),
                                ),
                              )
                            : PinjamImage(url: previewUrl, radius: 32, iconSize: 40),
                      ),
                    ),
                    _label('Link foto barang'),
                    TextFormField(
                      controller: _imageUrl,
                      keyboardType: TextInputType.url,
                      decoration: _decoration('https://i.imgur.com/contoh.jpg', field: 'image_url'),
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return null;
                        final ok = t.startsWith('http://') || t.startsWith('https://');
                        return ok ? null : 'Link tidak valid. Pastikan diawali https://';
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Link gambar JPG atau PNG. Boleh dikosongkan.',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: SaLinkColors.brown.withValues(alpha: 0.65),
                      ),
                    ),
                    _label('Nama barang'),
                    TextFormField(
                      controller: _name,
                      decoration: _decoration('Jas Lab Kimia Ukuran L', field: 'name'),
                      validator: _required,
                    ),
                    _label('Kategori'),
                    _dropdown(_category, kCategoryOptions, (v) => setState(() => _category = v)),
                    _label('Kondisi'),
                    _dropdown(_condition, kConditionOptions, (v) => setState(() => _condition = v)),
                    _label('Lokasi pengambilan'),
                    TextFormField(
                      controller: _location,
                      decoration: _decoration('Perpustakaan Pusat UI', field: 'pickup_location'),
                      validator: _required,
                    ),
                    _label('Maksimal lama pinjam (hari)'),
                    TextFormField(
                      controller: _maxDays,
                      keyboardType: TextInputType.number,
                      decoration: _decoration('7', field: 'max_duration_days'),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null) return 'Isi dengan angka.';
                        if (n < 1) return 'Minimal 1 hari.';
                        return null;
                      },
                    ),
                    _label('Uang jaminan'),
                    TextFormField(
                      controller: _deposit,
                      keyboardType: TextInputType.number,
                      decoration: _decoration('0', field: 'deposit_fee', prefix: 'Rp '),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return null;
                        final n = int.tryParse(t);
                        if (n == null) return 'Isi dengan angka.';
                        if (n < 0) return 'Uang jaminan tidak boleh minus.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Isi 0 kalau tanpa jaminan.',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: SaLinkColors.brown.withValues(alpha: 0.65),
                      ),
                    ),
                    _label('Deskripsi'),
                    TextFormField(
                      controller: _description,
                      maxLines: 5,
                      decoration: _decoration(
                        'Kelengkapan, kondisi detail, dan aturan pakainya',
                        field: 'description',
                      ),
                      validator: _required,
                    ),
                    if (_formError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _formError!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFB3261E),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    const Divider(color: Color(0xFFE6D9B5)),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        PinjamButton(
                          label: 'Batal',
                          outlined: true,
                          onPressed: _saving ? null : () => Navigator.pop(context, false),
                        ),
                        const SizedBox(width: 10),
                        PinjamButton(
                          label: _saving
                              ? 'Menyimpan...'
                              : (_isEdit ? 'Simpan Perubahan' : 'Pinjamkan Barang'),
                          onPressed: _saving ? null : _save,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}