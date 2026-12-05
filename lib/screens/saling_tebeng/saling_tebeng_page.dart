import 'package:flutter/material.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_form_page.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

class SalingTebengPage extends StatelessWidget {
  const SalingTebengPage({super.key});

  Future<void> _openOfferForm(BuildContext context) async {
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SalingTebengFormPage()),
    );
    if (success == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tawaran tebengan berhasil disimpan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saling Tebeng'),
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
      ),
      backgroundColor: SaLinkColors.cream,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: SaLinkColors.creamLight,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: SaLinkColors.brown, width: 2),
                boxShadow: const [
                  BoxShadow(color: SaLinkColors.brown, offset: Offset(4, 4)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.directions_car_outlined,
                    size: 76,
                    color: SaLinkColors.orange,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Berbagi perjalanan di sekitar kampus UI',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Anton',
                      fontSize: 22,
                      color: SaLinkColors.brown,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tawarkan kursi kosong di kendaraanmu dengan jadwal mingguan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: SaLinkColors.orange, height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openOfferForm(context),
                      icon: const Icon(Icons.add_road),
                      label: const Text('Tawarkan Tebengan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SaLinkColors.brown,
                        foregroundColor: SaLinkColors.yellow,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
