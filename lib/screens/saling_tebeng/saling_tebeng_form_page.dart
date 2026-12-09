import 'package:flutter/material.dart';
import 'package:salink_mobile/models/tebeng.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_theme.dart';
import 'package:salink_mobile/services/auth_service.dart';
import 'package:salink_mobile/services/saling_tebeng_service.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

class SalingTebengFormPage extends StatefulWidget {
  const SalingTebengFormPage({super.key});

  @override
  State<SalingTebengFormPage> createState() => _SalingTebengFormPageState();
}

class _SalingTebengFormPageState extends State<SalingTebengFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = SalingTebengService();
  final _store = TebengStore.instance;

  late final List<_TebengDayDraft> _days;
  String? _vehicleType;
  String? _capacity;
  bool _isLoading = false;

  List<_TebengScheduleDraft> get _schedules =>
      _days.expand((day) => day.schedules).toList();

  List<RideSchedule> _existingForDay(DateTime dayDate) {
    final username = _store.currentUsername;
    if (username == null || username.isEmpty) return const [];
    return _store.schedules
        .where(
          (s) =>
              s.isActive &&
              s.driverUsername == username &&
              TebengTheme.isSameDate(s.date, dayDate),
        )
        .toList()
      ..sort((a, b) => a.departureTime.compareTo(b.departureTime));
  }

  bool get _hasAnyExistingThisWeek =>
      _days.any((day) => _existingForDay(day.date).isNotEmpty);

  int get _maxCapacity =>
      TebengConstants.maxCapacityByType[_vehicleType] ?? 8;

  static const _weekdayNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat'];

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    var monday = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: today.weekday - 1));
    if (today.weekday >= DateTime.saturday) {
      monday = monday.add(const Duration(days: 7));
    }

    _days = List.generate(
      _weekdayNames.length,
      (index) => _TebengDayDraft(
        date: monday.add(Duration(days: index)),
        name: _weekdayNames[index],
      ),
    );
  }

  void _addSchedule(_TebengDayDraft day) {
    final origin = day.origin;
    final destination = day.destination;
    final time = day.time;
    if (origin == null || destination == null || time == null) {
      _showMessage('Pilih lokasi asal, tujuan, dan jam terlebih dahulu.');
      return;
    }
    if (origin.toLowerCase() == destination.toLowerCase()) {
      _showMessage('Lokasi asal dan tujuan tidak boleh sama.');
      return;
    }
    if (_schedules.any(
      (schedule) => schedule.date == day.date && schedule.time == time,
    )) {
      _showMessage('Sudah ada jadwal pada hari dan jam tersebut.');
      return;
    }

    setState(() {
      day.schedules.add(
        _TebengScheduleDraft(
          date: day.date,
          origin: origin,
          destination: destination,
          time: time,
        ),
      );
      day.origin = null;
      day.destination = null;
      day.time = null;
    });
  }

  void _removeSchedule(_TebengScheduleDraft schedule) {
    setState(() {
      _days
          .firstWhere((day) => day.date == schedule.date)
          .schedules
          .remove(schedule);
    });
  }

  Future<void> _cancelExistingSchedule(RideSchedule schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: TebengTheme.cream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: TebengTheme.darkBrown, width: 2),
        ),
        title: const Text(
          'Batalkan Jadwal',
          style: TextStyle(fontFamily: 'Anton', color: TebengTheme.darkBrown),
        ),
        content: const Text(
          'Batalkan jadwal ini?',
          style: TextStyle(color: TebengTheme.darkBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Tidak',
              style: TextStyle(color: TebengTheme.darkBrown),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: TebengTheme.primaryRust,
              foregroundColor: TebengTheme.white,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _service.cancelSchedule(schedule.id.toString());
    } catch (_) {
      // Tetap perbarui store lokal jika offline.
    }
    _store.cancelSchedule(schedule.id);
    if (mounted) {
      setState(() {});
      _showMessage('Jadwal berhasil dibatalkan.');
    }
  }

  Future<void> _submitForm() async {
    final token = await AuthService().getToken();
    if (token == null || token.isEmpty) {
      _showMessage('Silakan login untuk menawarkan tebengan.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_schedules.isEmpty && !_hasAnyExistingThisWeek) {
      _showMessage('Tambahkan minimal satu jadwal sebelum menyimpan.');
      return;
    }

    final rawSchedules = _schedules
        .map(
          (schedule) => {
            'date': _formatDate(schedule.date),
            'origin': schedule.origin,
            'destination': schedule.destination,
            'time': schedule.time,
          },
        )
        .toList();

    setState(() => _isLoading = true);
    try {
      final response = await _service.offerRide(
        vehicleType: _vehicleType!,
        capacity: int.parse(_capacity!),
        schedules: rawSchedules,
      );

      if (!mounted) return;
      final redirect = response.headers['location']?.toLowerCase() ?? '';
      if (response.statusCode >= 300 &&
          response.statusCode < 400 &&
          !redirect.contains('login')) {
        _store.addOfferedSchedules(
          vehicleType: _vehicleType!,
          capacity: int.parse(_capacity!),
          rawSchedules: rawSchedules,
        );
        Navigator.pop(context, true);
        return;
      }

      final message = redirect.contains('login')
          ? 'Silakan login kembali untuk menawarkan tebengan.'
          : response.statusCode == 200
          ? 'Tawaran tidak tersimpan. Periksa kembali jadwal dan data kendaraan.'
          : 'Gagal menyimpan tawaran: HTTP ${response.statusCode}.';
      _showMessage(message);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Terjadi kesalahan saat menyimpan: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _formatDayDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}';

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaLinkColors.cream,
      appBar: AppBar(
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
        title: const Text(
          'Tawarkan Tebengan',
          style: TextStyle(fontFamily: 'Anton', letterSpacing: 0.5),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInfoCard(),
                  const SizedBox(height: 16),
                  _buildVehicleCard(),
                  const SizedBox(height: 16),
                  _buildSchedulesCard(),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.maybePop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: SaLinkColors.brown,
                            side: const BorderSide(
                              color: SaLinkColors.brown,
                              width: 2,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('BATAL'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SaLinkColors.brown,
                            foregroundColor: SaLinkColors.yellow,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: SaLinkColors.yellow,
                                  ),
                                )
                              : const Text(
                                  'SIMPAN TAWARAN',
                                  style: TextStyle(
                                    fontFamily: 'Anton',
                                    letterSpacing: 0.5,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: SaLinkColors.orange),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Pilih jadwal keberangkatan untuk hari kerja. Jadwal yang ditambahkan akan berulang setiap minggu.',
              style: TextStyle(color: SaLinkColors.brown, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('KENDARAAN'),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _vehicleType,
                  isExpanded: true,
                  decoration: _inputDecoration('Jenis kendaraan'),
                  items: const [
                    DropdownMenuItem(value: 'motor', child: Text('Motor')),
                    DropdownMenuItem(value: 'mobil', child: Text('Mobil')),
                  ],
                  validator: (value) =>
                      value == null ? 'Pilih jenis kendaraan.' : null,
                  onChanged: _isLoading
                      ? null
                      : (value) => setState(() {
                          _vehicleType = value;
                          final cap = int.tryParse(_capacity ?? '');
                          if (cap != null && cap > _maxCapacity) {
                            _capacity = null;
                          }
                        }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _capacity,
                  isExpanded: true,
                  decoration: _inputDecoration('Kapasitas'),
                  items: List.generate(
                    _maxCapacity,
                    (index) => DropdownMenuItem(
                      value: '${index + 1}',
                      child: Text('${index + 1} kursi'),
                    ),
                  ),
                  validator: (value) =>
                      value == null ? 'Pilih kapasitas.' : null,
                  onChanged: _isLoading
                      ? null
                      : (value) => setState(() => _capacity = value),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSchedulesCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: _sectionTitle('JADWAL MINGGUAN')),
                Text(
                  '${_schedules.length} jadwal',
                  style: const TextStyle(
                    color: SaLinkColors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 430,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              itemCount: _days.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _buildDayCard(_days[index]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayCard(_TebengDayDraft day) {
    final existing = _existingForDay(day.date);
    final totalItems = existing.length + day.schedules.length;

    return SizedBox(
      width: 270,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: SaLinkColors.cream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SaLinkColors.brown, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    day.name.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Anton',
                      color: SaLinkColors.brown,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Text(
                  _formatDayDate(day.date),
                  style: const TextStyle(
                    color: SaLinkColors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: totalItems == 0
                  ? const Center(
                      child: Text(
                        'Belum ada jadwal',
                        style: TextStyle(color: SaLinkColors.orange),
                      ),
                    )
                  : ListView.separated(
                      itemCount: totalItems,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        if (index < existing.length) {
                          return _buildExistingScheduleTile(existing[index]);
                        }
                        return _buildScheduleTile(
                          day.schedules[index - existing.length],
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            _buildLocationDropdown(
              value: day.origin,
              hint: 'Lokasi asal',
              onChanged: (value) => setState(() => day.origin = value),
            ),
            const SizedBox(height: 8),
            _buildLocationDropdown(
              value: day.destination,
              hint: 'Lokasi tujuan',
              onChanged: (value) => setState(() => day.destination = value),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: day.time,
              isExpanded: true,
              decoration: _inputDecoration('Jam berangkat'),
              items: TebengConstants.timeChoices
                  .map(
                    (choice) => DropdownMenuItem(
                      value: choice.value,
                      child: Text(choice.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => day.time = value),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _isLoading ? null : () => _addSchedule(day),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('TAMBAH JADWAL'),
              style: OutlinedButton.styleFrom(
                foregroundColor: SaLinkColors.brown,
                side: const BorderSide(color: SaLinkColors.brown, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationDropdown({
    required String? value,
    required String hint,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: _inputDecoration(hint),
      items: TebengConstants.sortedLocations
          .map(
            (location) => DropdownMenuItem(
              value: location,
              child: Text(
                location,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: _isLoading ? null : onChanged,
    );
  }

  Widget _buildExistingScheduleTile(RideSchedule schedule) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: TebengTheme.accentYellow.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SaLinkColors.brown, width: 1.2),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available, size: 18, color: SaLinkColors.brown),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${schedule.origin} - ${schedule.destination}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SaLinkColors.brown,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  schedule.formattedDepartureTime,
                  style: const TextStyle(
                    color: SaLinkColors.orange,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Batalkan Jadwal',
            visualDensity: VisualDensity.compact,
            onPressed: _isLoading
                ? null
                : () => _cancelExistingSchedule(schedule),
            icon: const Icon(Icons.close, size: 18, color: SaLinkColors.brown),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleTile(_TebengScheduleDraft schedule) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: SaLinkColors.creamLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SaLinkColors.brown, width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.directions, size: 18, color: SaLinkColors.orange),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${schedule.origin} → ${schedule.destination}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SaLinkColors.brown,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  schedule.time.replaceFirst(':', '.'),
                  style: const TextStyle(
                    color: SaLinkColors.orange,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hapus jadwal',
            visualDensity: VisualDensity.compact,
            onPressed: _isLoading ? null : () => _removeSchedule(schedule),
            icon: const Icon(Icons.close, size: 18, color: SaLinkColors.brown),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontFamily: 'Anton',
        fontSize: 16,
        color: SaLinkColors.brown,
        letterSpacing: 0.5,
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: SaLinkColors.creamLight,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: SaLinkColors.brown, width: 2),
      boxShadow: const [
        BoxShadow(color: SaLinkColors.brown, offset: Offset(3, 3)),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: SaLinkColors.orange, fontSize: 12),
      filled: true,
      fillColor: SaLinkColors.creamLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: SaLinkColors.brown, width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: SaLinkColors.brown, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: SaLinkColors.orange, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.red, width: 1.2),
      ),
    );
  }
}

class _TebengDayDraft {
  final DateTime date;
  final String name;
  final List<_TebengScheduleDraft> schedules = [];
  String? origin;
  String? destination;
  String? time;

  _TebengDayDraft({required this.date, required this.name});
}

class _TebengScheduleDraft {
  final DateTime date;
  final String origin;
  final String destination;
  final String time;

  const _TebengScheduleDraft({
    required this.date,
    required this.origin,
    required this.destination,
    required this.time,
  });
}
