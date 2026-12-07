class Makanan {
  static const String mediaHost =
      'https://muhammad-hasbi52-salink.pws.cs.ui.ac.id';

  static const Map<String, String> lokasiChoices = {
    'kanmer': 'Kanmer (Kantin FH)',
    'kanvok': 'Kanvok (Kantin Vokasi)',
    'kancil': 'Kancil (Kantin Fasilkom)',
    'dallas': 'Dallas (Kantin FMIPA)',
    'kansas': 'Kansas (Kantin FIB)',
    'kanrik': 'Kanrik (Kantin RIK)',
    'kantek': 'Kantek (Kantin Teknik)',
    'bamen': 'Bamen (Kantin FIA)',
    'takor': 'Takor (Kantin FISIP)',
    'lainnya': 'Lainnya',
  };

  final int id;
  final String namaMakanan;
  final String deskripsi;
  final int porsi;
  final String? foto;
  final String lokasiPengambilan;
  final String lokasiLainnya;
  final String namaLokasiServer;
  final DateTime batasLayakKonsumsi;
  final bool isAvailable;
  final String pemberi;

  const Makanan({
    required this.id,
    required this.namaMakanan,
    required this.deskripsi,
    required this.porsi,
    this.foto,
    required this.lokasiPengambilan,
    this.lokasiLainnya = '',
    this.namaLokasiServer = '',
    required this.batasLayakKonsumsi,
    this.isAvailable = true,
    required this.pemberi,
  });

  String? get fotoUrl {
    if (foto == null || foto!.trim().isEmpty) return null;
    final raw = foto!.trim();
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    if (raw.startsWith('/')) {
      return '$mediaHost$raw';
    }
    return '$mediaHost/$raw';
  }

  String get namaLokasi {
    if (namaLokasiServer.isNotEmpty) return namaLokasiServer;
    if (lokasiPengambilan == 'lainnya') {
      return lokasiLainnya.isNotEmpty ? lokasiLainnya : 'Lokasi lainnya';
    }
    return lokasiChoices[lokasiPengambilan] ?? lokasiPengambilan;
  }

  factory Makanan.fromJson(Map<String, dynamic> json) {
    return Makanan(
      id: (json['id'] as num).toInt(),
      namaMakanan: (json['nama_makanan'] ?? '').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      porsi: (json['porsi'] as num?)?.toInt() ?? 1,
      foto: json['foto']?.toString(),
      lokasiPengambilan: (json['lokasi_pengambilan'] ?? 'kancil').toString(),
      lokasiLainnya: (json['lokasi_lainnya'] ?? '').toString(),
      namaLokasiServer: (json['nama_lokasi'] ?? '').toString(),
      batasLayakKonsumsi: DateTime.parse(
        json['batas_layak_konsumsi'].toString(),
      ).toLocal(),
      isAvailable: json['is_available'] as bool? ?? true,
      pemberi: (json['pemberi'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toPayload() {
    return {
      'nama_makanan': namaMakanan,
      'deskripsi': deskripsi,
      'porsi': porsi,
      'lokasi_pengambilan': lokasiPengambilan,
      'lokasi_lainnya': lokasiPengambilan == 'lainnya' ? lokasiLainnya : '',
      'batas_layak_konsumsi': batasLayakKonsumsi.toUtc().toIso8601String(),
      'is_available': isAvailable,
    };
  }
}

class JanjiTemu {
  final int id;
  final int makananId;
  final String makananNama;
  final String pengambil;
  final DateTime waktuJanji;
  final String status;
  final String statusDisplay;
  final DateTime createdAt;

  const JanjiTemu({
    required this.id,
    required this.makananId,
    required this.makananNama,
    required this.pengambil,
    required this.waktuJanji,
    required this.status,
    required this.statusDisplay,
    required this.createdAt,
  });

  factory JanjiTemu.fromJson(Map<String, dynamic> json) {
    return JanjiTemu(
      id: (json['id'] as num).toInt(),
      makananId: (json['makanan'] as num).toInt(),
      makananNama: (json['makanan_nama'] ?? '').toString(),
      pengambil: (json['pengambil'] ?? '').toString(),
      waktuJanji: DateTime.parse(json['waktu_janji'].toString()).toLocal(),
      status: (json['status'] ?? 'PENDING').toString(),
      statusDisplay: (json['status_display'] ?? json['status'] ?? 'Menunggu')
          .toString(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString()).toLocal()
          : DateTime.now(),
    );
  }
}