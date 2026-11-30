import 'package:flutter/material.dart';
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/services/saling_pinjam_service.dart';

class SalingPinjamFormPage extends StatefulWidget {
  final BorrowItem? itemToEdit;

  const SalingPinjamFormPage({super.key, this.itemToEdit});

  @override
  State<SalingPinjamFormPage> createState() => _SalingPinjamFormPageState();
}

class _SalingPinjamFormPageState extends State<SalingPinjamFormPage> {
  static const darkBrown = Color(0xFF4D2A00);
  static const primaryRust = Color(0xFFCC6F00);
  static const marigoldYellow = Color(0xFFF2A900);
  static const butterBg = Color(0xFFF9E6A8);
  static const creamInput = Color(0xFFFFF6DC);

  final _formKey = GlobalKey<FormState>();
  final SalingPinjamService _apiService = SalingPinjamService();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _depositController;
  late final TextEditingController _maxDaysController;
  late final TextEditingController _pickupLocationController;
  late final TextEditingController _imageUrlController;

  String _category = 'OTHER';
  String _condition = 'GOOD';
  bool _isLoading = false;

  final List<Map<String, String>> _categoryOptions = [
    {'value': 'ACADEMIC', 'label': 'Akademik & Formal (Jas Almamater, Toga, Kemeja)'},
    {'value': 'TRAVEL', 'label': 'Travel & Koper (Koper, Carrier, Tas Gunung)'},
    {'value': 'ELECTRONICS', 'label': 'Elektronik & Aksesori (Kalkulator, Adapter)'},
    {'value': 'TOOLS', 'label': 'Peralatan & Hobi (Perkakas Kos, Olahraga, Musik)'},
    {'value': 'OTHER', 'label': 'Lain-lain'},
  ];

  final List<Map<String, String>> _conditionOptions = [
    {'value': 'LIKE_NEW', 'label': 'Sangat Baik (Mulus)'},
    {'value': 'GOOD', 'label': 'Baik / Layak Pakai'},
    {'value': 'FAIR', 'label': 'Ada Minus (Tetap Berfungsi)'},
  ];

  final List<String> _locationSuggestions = [
    'Perpustakaan Pusat UI',
    'Kantin Pacil UI (Fasilkom)',
    'Gedung Lama Fasilkom UI',
    'Kutek UI (Kukusan Teknik)',
    'Kukel UI (Kukusan Kelurahan)',
    'Kosan Barel Margonda',
    'Stasiun Pondok Cina',
    'Stasiun Universitas Indonesia',
    'Balairung UI',
  ];

  @override
  void initState() {
    super.initState();
    final item = widget.itemToEdit;
    _nameController = TextEditingController(text: item?.name ?? '');
    _descriptionController = TextEditingController(text: item?.description ?? '');
    _depositController = TextEditingController(text: item?.depositFee ?? '0');
    _maxDaysController = TextEditingController(text: item?.maxDurationDays.toString() ?? '7');
    _pickupLocationController = TextEditingController(
      text: item?.pickupLocation ?? 'Perpustakaan Pusat UI',
    );
    _imageUrlController = TextEditingController(text: item?.imageUrl ?? '');

    if (item != null) {
      _category = item.category;
      _condition = item.condition;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _depositController.dispose();
    _maxDaysController.dispose();
    _pickupLocationController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final payload = {
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'category': _category,
      'condition': _condition,
      'max_duration_days': int.tryParse(_maxDaysController.text.trim()) ?? 7,
      'deposit_fee': int.tryParse(_depositController.text.trim()) ?? 0,
      'pickup_location': _pickupLocationController.text.trim(),
      'image_url': _imageUrlController.text.trim(),
    };

    final isEdit = widget.itemToEdit != null;
    final res = isEdit
        ? await _apiService.updateItem(widget.itemToEdit!.id, payload)
        : await _apiService.createItem(payload);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEdit
                ? 'Barang "${_nameController.text}" berhasil diperbarui!'
                : 'Barang "${_nameController.text}" berhasil didaftarkan untuk dipinjamkan!',
          ),
          backgroundColor: const Color(0xFF2F5A12),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Terjadi kesalahan saat menyimpan barang.'),
          backgroundColor: Colors.red[800],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.itemToEdit != null;

    return Scaffold(
      backgroundColor: butterBg,
      appBar: AppBar(
        backgroundColor: darkBrown,
        foregroundColor: marigoldYellow,
        elevation: 0,
        title: Text(
          isEdit ? 'EDIT BARANG PINJAMAN' : 'PINJAMKAN BARANG',
          style: const TextStyle(
            fontFamily: 'Anton',
            fontSize: 20,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: creamInput,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: darkBrown, width: 2),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: primaryRust, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isEdit
                            ? 'Ubah informasi barang pinjaman milikmu.'
                            : 'Daftarkan alat perkuliahan, toga, jas lab, atau perlengkapan kosanmu untuk dipinjam sesama mahasiswa UI.',
                        style: const TextStyle(fontSize: 12, color: darkBrown, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Nama Barang
              _buildLabel('NAMA BARANG'),
              TextFormField(
                controller: _nameController,
                decoration: _inputDecoration('Contoh: Jas Lab Kimia Ukuran L / Kalkulator fx-991EX'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Nama barang wajib diisi.';
                  if (val.trim().length > 200) return 'Maksimal 200 karakter.';
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Kategori
              _buildLabel('KATEGORI'),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: _inputDecoration(''),
                dropdownColor: creamInput,
                isExpanded: true,
                items: _categoryOptions.map((c) {
                  return DropdownMenuItem<String>(
                    value: c['value'],
                    child: Text(c['label']!, style: const TextStyle(fontSize: 13, color: darkBrown)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _category = val);
                },
              ),

              const SizedBox(height: 16),

              // Kondisi
              _buildLabel('KONDISI BARANG'),
              DropdownButtonFormField<String>(
                value: _condition,
                decoration: _inputDecoration(''),
                dropdownColor: creamInput,
                items: _conditionOptions.map((c) {
                  return DropdownMenuItem<String>(
                    value: c['value'],
                    child: Text(c['label']!, style: const TextStyle(fontSize: 13, color: darkBrown)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _condition = val);
                },
              ),

              const SizedBox(height: 16),

              // Durasi Maksimal & Jaminan
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('BATAS PINJAM (HARI)'),
                        TextFormField(
                          controller: _maxDaysController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('Misal: 7'),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) return 'Wajib diisi';
                            final numVal = int.tryParse(val.trim());
                            if (numVal == null || numVal < 1) return 'Min 1 hari';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('UANG JAMINAN (RP)'),
                        TextFormField(
                          controller: _depositController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('0 jika gratis'),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) return 'Wajib diisi';
                            final numVal = int.tryParse(val.trim());
                            if (numVal == null || numVal < 0) return 'Tidak valid';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Deskripsi
              _buildLabel('DESKRIPSI LENGKAP & KETENTUAN'),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: _inputDecoration('Jelaskan kelengkapan, cara pemakaian, dan aturan khusus saat mengembalikan...'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Deskripsi wajib diisi.';
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Titik Serah-Terima (Pickup Location)
              _buildLabel('TITIK TEMU SERAH-TERIMA (KAMPUS UI)'),
              TextFormField(
                controller: _pickupLocationController,
                decoration: _inputDecoration('Contoh: Kantin Pacil / Perpusat UI'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Titik temu wajib diisi.';
                  return null;
                },
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _locationSuggestions.map((loc) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        backgroundColor: creamInput,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                          side: const BorderSide(color: darkBrown, width: 1),
                        ),
                        label: Text(
                          loc,
                          style: const TextStyle(fontSize: 10, color: darkBrown, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () {
                          setState(() {
                            _pickupLocationController.text = loc;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 16),

              // Link Foto Barang
              _buildLabel('URL FOTO BARANG (OPSIONAL)'),
              TextFormField(
                controller: _imageUrlController,
                keyboardType: TextInputType.url,
                decoration: _inputDecoration('https://images.unsplash.com/...'),
                validator: (val) {
                  if (val != null && val.trim().isNotEmpty) {
                    if (!val.trim().startsWith('http://') && !val.trim().startsWith('https://')) {
                      return 'URL harus diawali http:// atau https://';
                    }
                  }
                  return null;
                },
              ),

              const SizedBox(height: 28),

              // Tombol Simpan
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryRust,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                      side: const BorderSide(color: darkBrown, width: 2),
                    ),
                  ),
                  onPressed: _isLoading ? null : _submitForm,
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          isEdit ? 'SIMPAN PERUBAHAN' : 'PINJAMKAN BARANG SEKARANG',
                          style: const TextStyle(
                            fontFamily: 'Anton',
                            fontSize: 16,
                            letterSpacing: 1,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Anton',
          fontSize: 12,
          color: darkBrown,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 12, color: darkBrown.withValues(alpha: 0.5)),
      filled: true,
      fillColor: creamInput,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkBrown, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkBrown, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryRust, width: 2.5),
      ),
    );
  }
}
