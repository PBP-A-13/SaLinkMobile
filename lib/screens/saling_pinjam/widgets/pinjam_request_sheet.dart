import 'package:flutter/material.dart';
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/screens/saling_pinjam/pinjam_utils.dart';
import 'package:salink_mobile/services/saling_pinjam_service.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

/// Bottom sheet "Ajukan Pinjam". Mengembalikan true kalau pengajuan berhasil dikirim.
Future<bool> showPinjamRequestSheet(
  BuildContext context, {
  required BorrowItem item,
  required DateTime startDate,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RequestSheet(item: item, startDate: startDate),
  );
  return result == true;
}

class _RequestSheet extends StatefulWidget {
  final BorrowItem item;
  final DateTime startDate;

  const _RequestSheet({required this.item, required this.startDate});

  @override
  State<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends State<_RequestSheet> {
  final SalingPinjamService _service = SalingPinjamService();
  final TextEditingController _notes = TextEditingController();

  late DateTime _start;
  late DateTime _end;
  List<DateTime> _endOptions = [];
  bool _submitting = false;
  bool _loadingEndOptions = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start = dateOnly(widget.startDate);
    _end = _start;
    _endOptions = endDateOptions(widget.item, _start);
    if (_endOptions.isNotEmpty) _end = _endOptions.first;
    _loadEndOptions();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _start.isBefore(today) ? today : _start,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _start = dateOnly(picked);
        _loadingEndOptions = true;
        _error = null;
      });
      await _loadEndOptions();
    }
  }

  Future<void> _loadEndOptions() async {
    try {
      final options = await _service.fetchAvailableEndDates(
        widget.item.id,
        _start,
      );
      if (!mounted) return;
      setState(() {
        _endOptions = options;
        _end = options.isEmpty ? _start : options.first;
        _loadingEndOptions = false;
        _error = options.isEmpty
            ? 'Tanggal ini sudah tidak tersedia untuk dipinjam.'
            : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _endOptions = [];
        _loadingEndOptions = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _submit() async {
    if (_loadingEndOptions || _endOptions.isEmpty) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final res = await _service.requestBorrow(
      itemId: widget.item.id,
      startDate: _start,
      endDate: _end,
      notes: _notes.text.trim(),
    );
    if (!mounted) return;

    if (res['success'] == true) {
      showPinjamSnack(
        context,
        res['message']?.toString() ??
            'Pengajuan terkirim, menunggu konfirmasi pemilik.',
      );
      Navigator.pop(context, true);
    } else {
      final errors = res['errors'];
      String message =
          res['message']?.toString() ?? 'Gagal mengajukan pinjaman.';
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        message = first is List && first.isNotEmpty
            ? first.first.toString()
            : first.toString();
      }
      setState(() {
        _submitting = false;
        _error = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: SaLinkColors.creamLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: SaLinkColors.brown.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(widget.item.name.toUpperCase(), style: anton(20)),
            const SizedBox(height: 2),
            Text(
              '${widget.item.pickupLocation} · Maks ${widget.item.maxDurationDays} hari · '
              '${depositLabel(widget.item.depositFee).toLowerCase()}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: SaLinkColors.orange,
              ),
            ),
            const SizedBox(height: 16),
            Text('Tanggal mulai', style: anton(12)),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: _pickStart,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: _boxDecoration(),
                child: Row(
                  children: [
                    const Icon(
                      Icons.event,
                      size: 18,
                      color: SaLinkColors.orange,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatLabel(_start),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: SaLinkColors.brown,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Tanggal kembali', style: anton(12)),
            const SizedBox(height: 6),
            if (_loadingEndOptions)
              const Center(
                child: CircularProgressIndicator(color: SaLinkColors.orange),
              )
            else if (_endOptions.isEmpty)
              Text(
                _error ?? 'Tidak ada tanggal pengembalian yang tersedia.',
                style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: _boxDecoration(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<DateTime>(
                    isExpanded: true,
                    value: _end,
                    dropdownColor: SaLinkColors.creamLight,
                    items: _endOptions
                        .map(
                          (d) => DropdownMenuItem(
                            value: d,
                            child: Text(
                              endOptionLabel(_start, d),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: SaLinkColors.brown,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _end = v);
                    },
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text('Catatan untuk pemilik', style: anton(12)),
            const SizedBox(height: 6),
            TextField(
              controller: _notes,
              maxLines: 3,
              style: const TextStyle(fontSize: 13, color: SaLinkColors.brown),
              decoration: InputDecoration(
                hintText: 'Jelaskan keperluan peminjaman dan kesepakatan waktu bertemu...',
                hintStyle: TextStyle(
                  fontSize: 12,
                  color: SaLinkColors.brown.withValues(alpha: 0.45),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE6D9B5)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE6D9B5)),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFB3261E),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PinjamButton(
                  label: 'Batal',
                  outlined: true,
                  onPressed: _submitting
                      ? null
                      : () => Navigator.pop(context, false),
                ),
                const SizedBox(width: 10),
                PinjamButton(
                  label: _submitting ? 'Mengirim...' : 'Ajukan Pinjam',
                  onPressed:
                      _submitting || _loadingEndOptions || _endOptions.isEmpty
                      ? null
                      : _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _boxDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: const Color(0xFFE6D9B5)),
  );
}
