import 'package:flutter_test/flutter_test.dart';
import 'package:salink_mobile/models/makanan.dart';

void main() {
  group('Makanan model', () {
    test('parses JSON from DRF MakananSerializer accurately', () {
      final json = {
        'id': 12,
        'nama_makanan': 'Nasi Padang Rendang',
        'deskripsi': 'Masih hangat, sisa rapat BEM',
        'porsi': 3,
        'foto': null,
        'lokasi_pengambilan': 'kancil',
        'lokasi_lainnya': '',
        'nama_lokasi': 'Kancil (Kantin Fasilkom)',
        'batas_layak_konsumsi': '2026-12-09T12:00:00Z',
        'is_available': true,
        'pemberi': 'hasbi',
      };

      final makanan = Makanan.fromJson(json);

      expect(makanan.id, 12);
      expect(makanan.namaMakanan, 'Nasi Padang Rendang');
      expect(makanan.porsi, 3);
      expect(makanan.namaLokasi, 'Kancil (Kantin Fasilkom)');
      expect(makanan.pemberi, 'hasbi');
      expect(makanan.isAvailable, isTrue);
    });

    test('falls back to lokasiLainnya when lokasiPengambilan is lainnya', () {
      final makanan = Makanan(
        id: 1,
        namaMakanan: 'Roti Bakar',
        deskripsi: 'Baru beli',
        porsi: 2,
        lokasiPengambilan: 'lainnya',
        lokasiLainnya: 'Perpusat UI',
        batasLayakKonsumsi: DateTime(2026, 12, 9, 18),
        pemberi: 'hasbi',
      );

      expect(makanan.namaLokasi, 'Perpusat UI');
    });
  });

  group('JanjiTemu model', () {
    test('parses JSON from DRF JanjiTemuSerializer accurately', () {
      final json = {
        'id': 5,
        'makanan': 12,
        'makanan_nama': 'Nasi Padang Rendang',
        'pengambil': 'budi',
        'waktu_janji': '2026-12-09T10:30:00Z',
        'status': 'PENDING',
        'status_display': 'Menunggu Persetujuan',
        'created_at': '2026-12-08T08:00:00Z',
      };

      final janji = JanjiTemu.fromJson(json);

      expect(janji.id, 5);
      expect(janji.makananId, 12);
      expect(janji.makananNama, 'Nasi Padang Rendang');
      expect(janji.pengambil, 'budi');
      expect(janji.status, 'PENDING');
      expect(janji.statusDisplay, 'Menunggu Persetujuan');
    });
  });
}