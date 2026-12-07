import 'package:flutter/material.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../widget/nubi_mascot.dart';

// ============================================================
// NUBI MASCOT DEMO SCREEN
// Tampilan galeri semua pose Nubi dengan animasi
// ============================================================

class NubiDemoScreen extends StatefulWidget {
  const NubiDemoScreen({super.key});

  @override
  State<NubiDemoScreen> createState() => _NubiDemoScreenState();
}

class _NubiDemoScreenState extends State<NubiDemoScreen> {
  NubiPose? _selectedPose;

  final Map<NubiPose, _PoseInfo> _poseInfoMap = {
    NubiPose.meditate: _PoseInfo(
      labelId: 'Meditasi',
      labelEn: 'Meditation',
      icon: Icons.self_improvement_rounded,
      descId: 'Tenangkan pikiran\ndan jiwa',
      descEn: 'Calm your mind\nand soul',
      color: const Color(0xFF7FFFD4),
      bgColor: const Color(0xFFE8FFF8),
    ),
    NubiPose.run: _PoseInfo(
      labelId: 'Berlari',
      labelEn: 'Running',
      icon: Icons.directions_run_rounded,
      descId: 'Yuk olahraga\nsetiap hari!',
      descEn: 'Let\'s exercise\nevery day!',
      color: const Color(0xFFFFD700),
      bgColor: const Color(0xFFFFFDE8),
    ),
    NubiPose.sleep: _PoseInfo(
      labelId: 'Tidur',
      labelEn: 'Sleep',
      icon: Icons.bedtime_rounded,
      descId: 'Tidur cukup\nuntuk kesehatan',
      descEn: 'Get enough sleep\nfor your health',
      color: const Color(0xFF87CEEB),
      bgColor: const Color(0xFFE8F4FF),
    ),
    NubiPose.study: _PoseInfo(
      labelId: 'Belajar',
      labelEn: 'Study',
      icon: Icons.menu_book_rounded,
      descId: 'Pelajari kebiasaan\nhidup sehat',
      descEn: 'Learn healthy\nlifestyle habits',
      color: const Color(0xFFFFA500),
      bgColor: const Color(0xFFFFF4E8),
    ),
    NubiPose.success: _PoseInfo(
      labelId: 'Sukses',
      labelEn: 'Success',
      icon: Icons.emoji_events_rounded,
      descId: 'Target kesehatan\ntercapai!',
      descEn: 'Health goal\nachieved!',
      color: const Color(0xFFFFD700),
      bgColor: const Color(0xFFFFFAE8),
    ),
    NubiPose.wave: _PoseInfo(
      labelId: 'Halo!',
      labelEn: 'Hello!',
      icon: Icons.health_and_safety_rounded,
      descId: 'Selamat datang\ndi SEHATI!',
      descEn: 'Welcome\nto SEHATI!',
      color: const Color(0xFF98FB98),
      bgColor: const Color(0xFFEEFFEE),
    ),
    NubiPose.doctor: _PoseInfo(
      labelId: 'Dokter',
      labelEn: 'Doctor',
      icon: Icons.health_and_safety_rounded,
      descId: 'Konsultasi\nkesehatan',
      descEn: 'Health\nconsultation',
      color: const Color(0xFFFF6B6B),
      bgColor: const Color(0xFFFFEEEE),
    ),
    NubiPose.drink: _PoseInfo(
      labelId: 'Minum Air',
      labelEn: 'Drink Water',
      icon: Icons.water_drop_rounded,
      descId: 'Cukupi asupan\nair harianmu',
      descEn: 'Meet your daily\nwater intake',
      color: const Color(0xFF87CEEB),
      bgColor: const Color(0xFFE8F8FF),
    ),
    NubiPose.eat: _PoseInfo(
      labelId: 'Makan Sehat',
      labelEn: 'Eat Healthy',
      icon: Icons.eco_rounded,
      descId: 'Konsumsi buah\ndan sayuran',
      descEn: 'Eat fruits\nand vegetables',
      color: const Color(0xFFFF8C69),
      bgColor: const Color(0xFFFFF0EC),
    ),
    NubiPose.fit: _PoseInfo(
      labelId: 'Fitness',
      labelEn: 'Fitness',
      icon: Icons.fitness_center_rounded,
      descId: 'Jaga kebugaran\ntubuhmu',
      descEn: 'Keep your body\nfit & active',
      color: const Color(0xFF90EE90),
      bgColor: const Color(0xFFEEFFEE),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    if (_selectedPose != null) {
      return _buildDetailView(context, isEn);
    }
    return _buildGalleryView(context, isEn);
  }

  Widget _buildGalleryView(BuildContext context, bool isEn) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FFF8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF7FFFD4).withOpacity(0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('🌿', style: TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Nubi',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D7A5F),
                    fontSize: 18,
                  ),
                ),
                Text(
                  context.trPair('Maskot SEHATI-AI', 'SEHATI-AI Mascot'),
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              context.trPair('Pilih pose untuk melihat animasi',
                  'Select a pose to preview animation'),
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final aspectRatio = constraints.maxWidth < 360 ? 0.68 : 0.76;
                return GridView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    MediaQuery.paddingOf(context).bottom + 24,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: aspectRatio,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: NubiPose.values.length,
                  itemBuilder: (context, index) {
                    final pose = NubiPose.values[index];
                    final info = _poseInfoMap[pose]!;
                    return _NubiPoseCard(
                      pose: pose,
                      info: info,
                      onTap: () => setState(() => _selectedPose = pose),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailView(BuildContext context, bool isEn) {
    final pose = _selectedPose!;
    final info = _poseInfoMap[pose]!;

    return Scaffold(
      backgroundColor: info.bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(Icons.arrow_back_ios_new, size: 16, color: info.color),
          ),
          onPressed: () => setState(() => _selectedPose = null),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              info.icon,
              size: 20,
              color: Color.lerp(info.color, Colors.black, 0.4),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                info.label(isEn),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color.lerp(info.color, Colors.black, 0.4),
                  fontSize: 19,
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Main animated mascot (skala aman di layar 320dp+)
              Center(
                child: NubiMascot(
                  pose: pose,
                  size: (MediaQuery.sizeOf(context).width * 0.46).clamp(130.0, 200.0),
                  autoPlay: true,
                ),
              ),
              const SizedBox(height: 24),

              // Info card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: info.color.withOpacity(0.15),
                    blurRadius: 20,
                    spreadRadius: 2,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(
                    info.icon,
                    size: 40, color: info.color,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    info.label(isEn),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color.lerp(info.color, Colors.black, 0.35),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    info.description(isEn),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _AnimationBadge(color: info.color, pose: pose),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Navigate between poses
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _NavButton(
                icon: Icons.chevron_left,
                color: info.color,
                onTap: () {
                  final idx = NubiPose.values.indexOf(pose);
                  setState(() {
                    _selectedPose = NubiPose.values[
                        (idx - 1 + NubiPose.values.length) %
                            NubiPose.values.length];
                  });
                },
              ),
              const SizedBox(width: 16),
              // Dot indicators
              ...NubiPose.values.map((p) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: p == pose ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: p == pose ? info.color : Colors.grey[300],
                      borderRadius: BorderRadius.circular(3),
                    ),
                  )),
              const SizedBox(width: 16),
              _NavButton(
                icon: Icons.chevron_right,
                color: info.color,
                onTap: () {
                  final idx = NubiPose.values.indexOf(pose);
                  setState(() {
                    _selectedPose =
                        NubiPose.values[(idx + 1) % NubiPose.values.length];
                  });
                },
              ),
            ],
          ),
          ],
        ),
      ),
      ),
    );
  }
}

// ============================================================
// HELPER WIDGETS
// ============================================================

class _PoseInfo {
  final String labelId;
  final String labelEn;
  final IconData icon;
  final String descId;
  final String descEn;
  final Color color;
  final Color bgColor;
  const _PoseInfo({
    required this.labelId,
    required this.labelEn,
    required this.icon,
    required this.descId,
    required this.descEn,
    required this.color,
    required this.bgColor,
  });

  String label(bool isEn) => isEn ? labelEn : labelId;
  String description(bool isEn) => isEn ? descEn : descId;
}

class _NubiPoseCard extends StatelessWidget {
  final NubiPose pose;
  final _PoseInfo info;
  final VoidCallback onTap;

  const _NubiPoseCard({
    required this.pose,
    required this.info,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: info.bgColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: info.color.withOpacity(0.12),
              blurRadius: 12,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: info.color.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated mascot preview
            NubiMascot(
              pose: pose,
              size: 100,
              autoPlay: true,
            ),
            const SizedBox(height: 4),
            Icon(info.icon, size: 16, color: info.color,
            ),
            const SizedBox(height: 2),
            Text(
              info.label(isEn),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color.lerp(info.color, Colors.black, 0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimationBadge extends StatelessWidget {
  final Color color;
  final NubiPose pose;
  const _AnimationBadge({required this.color, required this.pose});

  String _animDesc(bool isEn) {
    switch (pose) {
      case NubiPose.meditate:
        return isEn
            ? 'Float • Glow Pulse • Orbit Particles'
            : 'Melayang • Denyut Cahaya • Partikel Orbit';
      case NubiPose.run:
        return isEn
            ? 'Bounce • Tilt • Sparkles'
            : 'Memantul • Miring • Kilauan';
      case NubiPose.sleep:
        return isEn
            ? 'Gentle Rock • ZZZ Float'
            : 'Ayunan Lembut • ZZZ Melayang';
      case NubiPose.study:
        return isEn
            ? 'Soft Bob • Star Pulse'
            : 'Gerak Lembut • Denyut Bintang';
      case NubiPose.success:
        return isEn
            ? 'Scale Bounce • Confetti'
            : 'Pantulan Skala • Konfeti';
      case NubiPose.wave:
        return isEn
            ? 'Swing • Diamond Sparkles'
            : 'Mengayun • Kilau Berlian';
      case NubiPose.doctor:
        return isEn
            ? 'Float • Heartbeat ECG'
            : 'Melayang • Detak ECG';
      case NubiPose.drink:
        return isEn
            ? 'Tilt • Water Droplets'
            : 'Miring • Tetesan Air';
      case NubiPose.eat:
        return isEn
            ? 'Bite Bob • Food Shine'
            : 'Gerak Kunyah • Kilau Makanan';
      case NubiPose.fit:
        return isEn
            ? 'Curl Up-Down • Energy Burst'
            : 'Angkat Beban • Ledakan Energi';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 12, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              _animDesc(isEn),
              style: TextStyle(
                fontSize: 10,
                color: Color.lerp(color, Colors.black, 0.35),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _NavButton(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: color),
      ),
    );
  }
}
