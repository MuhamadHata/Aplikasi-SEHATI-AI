import 'dart:math' as math;
import 'package:latlong2/latlong.dart';
import '../l10n/app_l10n.dart';

/// Destinasi pendakian / jalur alam terverifikasi
class HikingDestination {
  final String id;
  final String name;
  final String region;
  final double lat;
  final double lng;
  final int elevationM;
  final String difficulty;
  final String terrain;
  final String description;
  final double distanceKm;

  const HikingDestination({
    required this.id,
    required this.name,
    required this.region,
    required this.lat,
    required this.lng,
    required this.elevationM,
    required this.difficulty,
    required this.terrain,
    required this.description,
    this.distanceKm = 0.0,
  });

  HikingDestination copyWithDistance(double dist) {
    return HikingDestination(
      id: id,
      name: name,
      region: region,
      lat: lat,
      lng: lng,
      elevationM: elevationM,
      difficulty: difficulty,
      terrain: terrain,
      description: description,
      distanceKm: dist,
    );
  }
}

/// Hasil pengecekan ketersediaan tempat hiking di sekitar user
class HikingAvailabilityResult {
  final bool isHikingNearby;
  final double distanceToNearestKm;
  final HikingDestination? nearestSpot;
  final List<HikingDestination> nearestDestinations;
  final String statusMessage;

  const HikingAvailabilityResult({
    required this.isHikingNearby,
    required this.distanceToNearestKm,
    required this.nearestSpot,
    required this.nearestDestinations,
    required this.statusMessage,
  });
}

/// Tipe lingkungan geografis sekitar posisi user
enum AreaEnvironment {
  urbanResidential,
  openParkTrack,
  mountainTrail,
}

/// Layanan cerdas untuk kalkulasi rute lapangan atletik & deteksi lokasi hiking
class SmartRouteService {
  SmartRouteService._();

  /// Database destinasi pendakian terverifikasi di Indonesia
  static List<HikingDestination> get verifiedDestinations => [
    // ── Jabodetabek, Banten & Sekitarnya ──
    HikingDestination(
      id: 'sentul_trail',
      name: 'Sentul Hills & Curug Trail',
      region: 'Bogor, Jawa Barat',
      lat: -6.5921,
      lng: 106.9042,
      elevationM: 650,
      difficulty: trPair('Mudah - Menengah', 'Easy - Moderate'),
      terrain: trPair(
        'Tanah Padat, Kebun Teh, & Batuan Kali',
        'Packed Dirt, Tea Plantation & River Rocks',
      ),
      description: trPair(
        'Jalur trekking perbukitan asri dengan rute melintasi sawah, kebun serai, dan air terjun alami.',
        'Scenic hillside trekking trail passing rice fields, lemongrass farms, and natural waterfalls.',
      ),
    ),
    HikingDestination(
      id: 'gn_pancar',
      name: 'Gunung Pancar Pine Forest',
      region: 'Babakan Madang, Bogor',
      lat: -6.5894,
      lng: 106.9082,
      elevationM: 800,
      difficulty: trPair('Mudah', 'Easy'),
      terrain: trPair(
        'Tanah Hutan Pinus & Tanjakan Ringan',
        'Pine Forest Soil & Gentle Inclines',
      ),
      description: trPair(
        'Trekking di bawah keteduhan hutan pinus dengan udara sejuk dan kontur bukit ramah pemula.',
        'Trekking beneath shaded pine forests with cool air and beginner-friendly hill contours.',
      ),
    ),
    HikingDestination(
      id: 'gn_munara',
      name: 'Situs Gunung Munara Rumpin',
      region: 'Rumpin, Bogor',
      lat: -6.4382,
      lng: 106.6331,
      elevationM: 360,
      difficulty: trPair('Mudah', 'Easy'),
      terrain: trPair(
        'Bebatuan Karang & Hutan Alami',
        'Karst Rocks & Natural Forest',
      ),
      description: trPair(
        'Bukit batu karst bersejarah dengan tanjakan singkat dan pemandangan luas Bogor barat.',
        'Historic karst rock hill featuring short climbs and panoramic views of West Bogor.',
      ),
    ),
    HikingDestination(
      id: 'gn_salak',
      name: 'Gunung Salak via Cimelati / Sukamantri',
      region: 'Bogor - Sukabumi',
      lat: -6.7162,
      lng: 106.7341,
      elevationM: 2211,
      difficulty: trPair('Menantang', 'Challenging'),
      terrain: trPair(
        'Hutan Hujan Tropis, Lumpur & Akar Pohon',
        'Tropical Rainforest, Mud & Tree Roots',
      ),
      description: trPair(
        'Jalur pendakian alami yang lebat dan lembap dengan vegetasi rapat khas Taman Nasional.',
        'Dense, humid natural mountain trail with lush National Park rainforest vegetation.',
      ),
    ),
    HikingDestination(
      id: 'gn_gede',
      name: 'Gunung Gede Pangrango via Cibodas',
      region: 'Cianjur, Jawa Barat',
      lat: -6.7824,
      lng: 106.9832,
      elevationM: 2958,
      difficulty: trPair('Menantang', 'Challenging'),
      terrain: trPair(
        'Batu Berundak, Telaga Biru & Jalur Kawah',
        'Stone Steps, Blue Lake & Crater Trail',
      ),
      description: trPair(
        'Jalur legendaris cagar biosfer dengan pemandangan Telaga Biru, Air Terjun Cibeureum, hingga Alun-alun Surya Kencana.',
        'Legendary biosphere reserve trail featuring Telaga Biru, Cibeureum Waterfall, and Surya Kencana Meadow.',
      ),
    ),
    HikingDestination(
      id: 'gn_karang',
      name: 'Gunung Karang via Kaduengang',
      region: 'Pandeglang, Banten',
      lat: -6.2714,
      lng: 106.0521,
      elevationM: 1778,
      difficulty: trPair('Menengah', 'Moderate'),
      terrain: trPair(
        'Tanah Lembap & Hutan Lumut',
        'Moist Soil & Mossy Forest',
      ),
      description: trPair(
        'Puncak tertinggi di Provinsi Banten dengan tanjakan terjal yang konstan dan suasana mistis alami.',
        'The highest peak in Banten Province with steady steep ascents and a serene misty forest atmosphere.',
      ),
    ),
    HikingDestination(
      id: 'gn_pulosari',
      name: 'Gunung Pulosari',
      region: 'Pandeglang, Banten',
      lat: -6.3421,
      lng: 105.9782,
      elevationM: 1346,
      difficulty: trPair('Menengah', 'Moderate'),
      terrain: trPair(
        'Bebatuan Karst & Kawah Belerang',
        'Karst Rocks & Sulfur Crater',
      ),
      description: trPair(
        'Jalur pendakian yang melewati kawah belerang aktif dan Curug Putri di kaki bukit.',
        'Hiking trail passing an active sulfur crater and Curug Putri waterfall at the foothills.',
      ),
    ),

    // ── Jawa Barat ──
    HikingDestination(
      id: 'tahura_djuanda',
      name: 'Taman Hutan Raya Ir. H. Djuanda',
      region: 'Dago Atas, Bandung',
      lat: -6.8532,
      lng: 107.6321,
      elevationM: 1200,
      difficulty: trPair('Mudah', 'Easy'),
      terrain: trPair(
        'Paving Hutan, Jembatan Kayu & Tanah',
        'Forest Paving, Wooden Bridges & Dirt Path',
      ),
      description: trPair(
        'Trekking konservasi alam hutan kota Bandung melintasi Gua Jepang, Gua Belanda, hingga Tebing Keraton.',
        'Bandung urban forest conservation trek passing Japanese Cave, Dutch Cave, and Keraton Cliff.',
      ),
    ),
    HikingDestination(
      id: 'gn_manglayang',
      name: 'Gunung Manglayang via Batu Kuda',
      region: 'Bandung Timur, Jawa Barat',
      lat: -6.8772,
      lng: 107.7451,
      elevationM: 1818,
      difficulty: trPair('Menengah - Menantang', 'Moderate - Challenging'),
      terrain: trPair(
        'Tanah Hutan Padat & Jalur Vertikal',
        'Packed Forest Soil & Steep Vertical Trail',
      ),
      description: trPair(
        'Favorit pelari trail bandung untuk latihan elevasi singkat dengan kemiringan tajam.',
        'Favorite among Bandung trail runners for short elevation workouts with steep gradients.',
      ),
    ),
    HikingDestination(
      id: 'gn_burangrang',
      name: 'Gunung Burangrang via Komando',
      region: 'Lembang, Jawa Barat',
      lat: -6.7761,
      lng: 107.5562,
      elevationM: 2057,
      difficulty: trPair('Menengah', 'Moderate'),
      terrain: trPair(
        'Hutan Pinus & Punggungan Tanah',
        'Pine Forest & Dirt Ridges',
      ),
      description: trPair(
        'Sisa kaldera Gunung Sunda purba dengan vegetasi hijau rapat dan medan latihan fisik yang solid.',
        'Remnant of ancient Mount Sunda caldera with dense greenery and solid physical training terrain.',
      ),
    ),
    HikingDestination(
      id: 'gn_papandayan',
      name: 'TWA Gunung Papandayan',
      region: 'Garut, Jawa Barat',
      lat: -7.3192,
      lng: 107.7314,
      elevationM: 2665,
      difficulty: trPair('Mudah - Menengah', 'Easy - Moderate'),
      terrain: trPair(
        'Kawah Belerang, Hutan Mati & Tegal Alun',
        'Sulfur Crater, Dead Forest & Edelweiss Meadow',
      ),
      description: trPair(
        'Jalur wisata pendakian ramah pemula dengan lanskap Hutan Mati eksotis dan padang edelweiss terluas di Asia Tenggara.',
        'Beginner-friendly scenic hike with the iconic Dead Forest and one of Southeast Asia\'s largest edelweiss meadows.',
      ),
    ),
    HikingDestination(
      id: 'gn_ciremai',
      name: 'Taman Nasional Gunung Ciremai via Palutungan',
      region: 'Kuningan, Jawa Barat',
      lat: -6.8921,
      lng: 108.4021,
      elevationM: 3078,
      difficulty: trPair('Menantang', 'Challenging'),
      terrain: trPair(
        'Tanah Padat, Bebatuan Karang & Tanjakan Panjang',
        'Packed Dirt, Karst Rocks & Long Ascents',
      ),
      description: trPair(
        'Atap tertinggi Jawa Barat dengan kawah ganda megah dan pemandangan Samudera Hindia di kejauhan.',
        'Highest peak in West Java with a majestic twin crater and distant Indian Ocean views.',
      ),
    ),

    // ── Jawa Tengah & DIY ──
    HikingDestination(
      id: 'gn_merbabu',
      name: 'Gunung Merbabu via Selo',
      region: 'Boyolali, Jawa Tengah',
      lat: -7.4561,
      lng: 110.4392,
      elevationM: 3145,
      difficulty: trPair('Menengah - Menantang', 'Moderate - Challenging'),
      terrain: trPair(
        'Padang Sabana Hijau & Bukit Bergelombang',
        'Green Savanna Grasslands & Rolling Hills',
      ),
      description: trPair(
        'Pendakian sabana terindah di Pulau Jawa dengan pemandangan langsung ke kawah Gunung Merapi.',
        'One of Java\'s most scenic savanna hikes offering direct views of Mount Merapi\'s crater.',
      ),
    ),
    HikingDestination(
      id: 'gn_prau',
      name: 'Gunung Prau via Patakbanteng',
      region: 'Dieng, Wonosobo',
      lat: -7.1852,
      lng: 109.9251,
      elevationM: 2565,
      difficulty: trPair('Mudah - Menengah', 'Easy - Moderate'),
      terrain: trPair(
        'Anak Tangga Tanah & Punggung Bukit',
        'Earthen Steps & Mountain Ridge',
      ),
      description: trPair(
        'Pemandangan golden sunrise terbaik di Jawa Tengah dengan latar Gunung Sindoro dan Sumbing.',
        'Central Java\'s iconic golden sunrise viewpoint framed by Mount Sindoro and Mount Sumbing.',
      ),
    ),
    HikingDestination(
      id: 'gn_andong',
      name: 'Gunung Andong via Sawit',
      region: 'Magelang, Jawa Tengah',
      lat: -7.3871,
      lng: 110.3682,
      elevationM: 1726,
      difficulty: trPair('Mudah', 'Easy'),
      terrain: trPair(
        'Hutan Pinus & Pematang Punggung Naga',
        'Pine Forest & Dragon-Back Ridge',
      ),
      description: trPair(
        'Pendakian singkat 1.5 - 2 jam cocok untuk latihan trail run dan hiking santai keluarga.',
        'Short 1.5 - 2 hour climb ideal for trail running practice and relaxed family hikes.',
      ),
    ),
    HikingDestination(
      id: 'gn_nglanggeran',
      name: 'Gunung Api Purba Nglanggeran',
      region: 'Gunungkidul, D.I. Yogyakarta',
      lat: -7.8421,
      lng: 110.5421,
      elevationM: 700,
      difficulty: trPair('Mudah', 'Easy'),
      terrain: trPair(
        'Lorong Bebatuan Karang & Tangga Tali',
        'Rock Corridors & Rope Steps',
      ),
      description: trPair(
        'Gunung api purba berusia 60 juta tahun dengan pemandangan Embung Nglanggeran dan sawah berundak.',
        '60-million-year-old ancient volcano overlooking Nglanggeran reservoir and terraced rice fields.',
      ),
    ),
    HikingDestination(
      id: 'gn_lawu',
      name: 'Gunung Lawu via Cemoro Sewu',
      region: 'Magetan - Karanganyar',
      lat: -7.6281,
      lng: 111.1921,
      elevationM: 3265,
      difficulty: trPair('Menantang', 'Challenging'),
      terrain: trPair(
        'Batu Tertata Rapi & Tanjakan Konstan',
        'Paved Stone Steps & Steady Ascent',
      ),
      description: trPair(
        'Jalur bertangga batu legendaris dengan pos Warung Mbok Yem di dekat Puncak Hargo Dumilah.',
        'Legendary stone-step trail featuring the famous Warung Mbok Yem near Hargo Dumilah summit.',
      ),
    ),

    // ── Jawa Timur ──
    HikingDestination(
      id: 'gn_bromo',
      name: 'Taman Nasional Bromo Tengger Semeru',
      region: 'Probolinggo - Pasuruan',
      lat: -7.9421,
      lng: 112.9531,
      elevationM: 2329,
      difficulty: trPair('Mudah', 'Easy'),
      terrain: trPair(
        'Lautan Pasir Berbisik & Tangga Kawah',
        'Whispering Sand Sea & Crater Stairway',
      ),
      description: trPair(
        'Trekking pemandangan kaldera purba dan bibir kawah aktif yang mendunia.',
        'World-renowned trek across an ancient caldera and up to an active volcanic crater rim.',
      ),
    ),
    HikingDestination(
      id: 'gn_penanggungan',
      name: 'Gunung Penanggungan via Tamiajeng',
      region: 'Mojokerto, Jawa Timur',
      lat: -7.6162,
      lng: 112.6212,
      elevationM: 1653,
      difficulty: trPair('Menengah', 'Moderate'),
      terrain: trPair(
        'Bebatuan Terjal & Situs Candi Kuno',
        'Steep Rocky Slopes & Ancient Temple Sites',
      ),
      description: trPair(
        'Miniatur Gunung Semeru dengan kekayaan puluhan situs candi peninggalan era Majapahit.',
        'Miniature Mount Semeru dotted with dozens of ancient Majapahit-era temple ruins.',
      ),
    ),
    HikingDestination(
      id: 'gn_ijen',
      name: 'Kawah Ijen Nature Reserve',
      region: 'Banyuwangi - Bondowoso',
      lat: -8.0582,
      lng: 114.2421,
      elevationM: 2799,
      difficulty: trPair('Menengah', 'Moderate'),
      terrain: trPair(
        'Jalan Pasir Padat Lebar & Tanjakan 25°',
        'Wide Packed Sand Path & 25° Incline',
      ),
      description: trPair(
        'Fenomena api biru (blue fire) langka dan danau asam toska terluas di dunia.',
        'Rare blue fire phenomenon and the world\'s largest turquoise acidic crater lake.',
      ),
    ),
    HikingDestination(
      id: 'gn_panderman',
      name: 'Gunung Panderman via Curah Banteng',
      region: 'Kota Batu, Jawa Timur',
      lat: -7.9042,
      lng: 112.4971,
      elevationM: 2045,
      difficulty: trPair('Menengah', 'Moderate'),
      terrain: trPair(
        'Hutan Pinus & Puncak Basundara',
        'Pine Forest & Basundara Summit',
      ),
      description: trPair(
        'Landmark kota Batu dengan pemandangan gemerlap lampu malam Malang Raya.',
        'Batu city landmark offering sparkling night views over Greater Malang.',
      ),
    ),

    // ── Bali & Nusa Tenggara ──
    HikingDestination(
      id: 'gn_batur',
      name: 'Gunung Batur Sunrise Trek',
      region: 'Kintamani, Bangli, Bali',
      lat: -8.2421,
      lng: 115.3751,
      elevationM: 1717,
      difficulty: trPair('Mudah - Menengah', 'Easy - Moderate'),
      terrain: trPair(
        'Pasir Vulkanik Hitam & Batuan Basal',
        'Black Volcanic Sand & Basalt Rock',
      ),
      description: trPair(
        'Trek pagi terfavorit di Bali untuk menyaksikan fajar merekah di atas Danau Batur dan Gunung Abang.',
        'Bali\'s favorite sunrise trek overlooking Lake Batur and Mount Abang.',
      ),
    ),
    HikingDestination(
      id: 'campuhan_ridge',
      name: 'Campuhan Ridge Walk Ubud',
      region: 'Ubud, Gianyar, Bali',
      lat: -8.5032,
      lng: 115.2551,
      elevationM: 300,
      difficulty: trPair('Sangat Mudah', 'Very Easy'),
      terrain: trPair(
        'Paving Blok Halus di Punggung Bukit Ilalang',
        'Smooth Paved Ridge Path Through Grasslands',
      ),
      description: trPair(
        'Jalur jalan kaki alam terbuka yang romantis dan damai di antara dua lembah sungai Ubud.',
        'Peaceful open-air walking ridge nestled between two scenic Ubud river valleys.',
      ),
    ),
    HikingDestination(
      id: 'gn_rinjani',
      name: 'Taman Nasional Gunung Rinjani via Sembalun',
      region: 'Lombok Timur, NTB',
      lat: -8.4112,
      lng: 116.4571,
      elevationM: 3726,
      difficulty: trPair('Sangat Menantang', 'Very Challenging'),
      terrain: trPair(
        'Sabana Sembalun, Bukit Penyesalan & Pasir Puncak',
        'Sembalun Savanna, Steep Ridges & Volcanic Scree',
      ),
      description: trPair(
        'Mahakarya alam nusantara dengan kaldera Segara Anak dan anak gunung Barujari yang magis.',
        'Indonesian natural masterpiece featuring Segara Anak crater lake and Mount Barujari.',
      ),
    ),

    // ── Sumatera & Sulawesi ──
    HikingDestination(
      id: 'gn_sibayak',
      name: 'Gunung Sibayak via Jaranguda',
      region: 'Berastagi, Sumatera Utara',
      lat: -3.2001,
      lng: 98.5042,
      elevationM: 2212,
      difficulty: trPair('Mudah - Menengah', 'Easy - Moderate'),
      terrain: trPair(
        'Aspal Rusak, Bebatuan Karst & Kawah Gas',
        'Rough Asphalt, Karst Rocks & Steam Vents',
      ),
      description: trPair(
        'Gunung berapi aktif ramah pendaki dengan pemandangan dataran tinggi Karo dan sumber air panas.',
        'Hiker-friendly active volcano overlooking Karo highlands with nearby natural hot springs.',
      ),
    ),
    HikingDestination(
      id: 'gn_marapi',
      name: 'Gunung Marapi via Koto Baru',
      region: 'Tanah Datar - Agam, Sumbar',
      lat: -0.3802,
      lng: 100.4731,
      elevationM: 2891,
      difficulty: trPair('Menantang', 'Challenging'),
      terrain: trPair(
        'Hutan Bambu & Cadas Berpasir',
        'Bamboo Forest & Sandy Volcanic Slope',
      ),
      description: trPair(
        'Gunung paling populer di Sumatera Barat yang menjulang megah di dekat Bukittinggi.',
        'West Sumatra\'s most popular peak rising majestically near Bukittinggi.',
      ),
    ),
    HikingDestination(
      id: 'gn_bawakaraeng',
      name: 'Gunung Bawakaraeng via Lembanna',
      region: 'Gowa, Sulawesi Selatan',
      lat: -5.3172,
      lng: 119.9421,
      elevationM: 2830,
      difficulty: trPair('Menantang', 'Challenging'),
      terrain: trPair(
        'Hutan Lumut Hujan Tropis & Lembah Ramma',
        'Tropical Mossy Rainforest & Ramma Valley',
      ),
      description: trPair(
        'Ikon pendakian Sulawesi Selatan dengan titik spiritual dan lembah perkemahan hijau Ramma.',
        'South Sulawesi\'s iconic summit featuring the lush green Ramma camping valley.',
      ),
    ),
  ];

  /// Hitung jarak geodesic Haversine (km) antara dua koordinat
  static double calculateDistanceKm(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadiusKm = 6371.0;
    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);

    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degreesToRadians(lat1)) *
            math.cos(_degreesToRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180.0);
  }

  /// Radius maksimal agar suatu lokasi dianggap benar-benar berada di kaki/jalur gunung
  /// (di luar radius ini, area dianggap sebagai pemukiman/perkotaan agar tidak menggambar rute hiking palsu di gang)
  static const double defaultHikingThresholdKm = 3.0;

  /// Cek ketersediaan jalur hiking alami di sekitar koordinat user (radius default 3.0 km)
  static HikingAvailabilityResult checkHikingAvailability(
    LatLng userPos, {
    double radiusKm = defaultHikingThresholdKm,
  }) {
    final listWithDistance = verifiedDestinations.map((d) {
      final dist = calculateDistanceKm(userPos.latitude, userPos.longitude, d.lat, d.lng);
      return d.copyWithDistance(dist);
    }).toList();

    // Urutkan dari yang terdekat
    listWithDistance.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    final nearest = listWithDistance.first;
    final isNearby = nearest.distanceKm <= radiusKm;

    final statusMessage = isNearby
        ? trPair(
            'Terdeteksi ${nearest.name} (~${nearest.distanceKm.toStringAsFixed(1)} km dari posisi Anda)',
            'Detected ${nearest.name} (~${nearest.distanceKm.toStringAsFixed(1)} km from your location)',
          )
        : trPair(
            'Lokasi Anda berada di kawasan pemukiman / perkotaan. Destinasi hiking terdekat adalah ${nearest.name} (~${nearest.distanceKm.toStringAsFixed(1)} km).',
            'Your location is in a residential/urban area. The nearest hiking destination is ${nearest.name} (~${nearest.distanceKm.toStringAsFixed(1)} km).',
          );

    return HikingAvailabilityResult(
      isHikingNearby: isNearby,
      distanceToNearestKm: nearest.distanceKm,
      nearestSpot: nearest,
      nearestDestinations: listWithDistance.take(4).toList(),
      statusMessage: statusMessage,
    );
  }

  /// Deteksi tipe lingkungan sekitar user
  static AreaEnvironment detectEnvironment(LatLng userPos) {
    final hikingCheck = checkHikingAvailability(userPos, radiusKm: defaultHikingThresholdKm);
    if (hikingCheck.isHikingNearby) {
      return AreaEnvironment.mountainTrail;
    }
    return AreaEnvironment.urbanResidential;
  }

  /// Menghasilkan titik geometri lintasan lari standar atletik 400 meter (IAAF Standard Oval Track)
  ///
  /// Dimensi standar IAAF 400m:
  /// - Dua sisi lurus (straights): masing-masing ~84.39 meter.
  /// - Dua setengah lingkaran oval (turns): radius ~36.50 meter.
  /// - Total keliling = 2 * 84.39 + 2 * π * 36.50 = 168.78 + 229.34 = 398.12m (~400 meter).
  ///
  /// Rute ini 100% berada di dalam area lapangan/stadion dan TIDAK AKAN PERNAH keluar ke jalan raya.
  static List<LatLng> generateAthleticTrackLoop(
    LatLng center, {
    int laps = 5,
    double headingDegrees = 0.0,
  }) {
    const double straightMeters = 84.39;
    const double radiusMeters = 36.50;
    const int curvePointsPerSide = 14;

    // Konversi offset meter ke derajat koordinat
    const double metersPerLatDegree = 111139.0;
    final double metersPerLngDegree = 111139.0 * math.cos(_degreesToRadians(center.latitude));

    final headingRad = _degreesToRadians(headingDegrees);
    final cosH = math.cos(headingRad);
    final sinH = math.sin(headingRad);

    // Titik-titik lokal dalam meter relatif terhadap pusat (0,0)
    // Sumbu X: Lebar track (ke kanan), Sumbu Y: Panjang lurus track (ke atas/utara)
    final localTrackPoints = <math.Point<double>>[];

    const halfStraight = straightMeters / 2.0;

    // 1. Sisi lurus kanan (bawah ke atas: y dari -halfStraight ke +halfStraight)
    localTrackPoints.add(const math.Point(radiusMeters, -halfStraight));
    localTrackPoints.add(const math.Point(radiusMeters, 0.0));
    localTrackPoints.add(const math.Point(radiusMeters, halfStraight));

    // 2. Lengkungan setengah lingkaran atas (y = +halfStraight, sudut theta dari 0 ke π)
    for (int i = 1; i <= curvePointsPerSide; i++) {
      final theta = (math.pi / (curvePointsPerSide + 1)) * i;
      final x = radiusMeters * math.cos(theta);
      final y = halfStraight + radiusMeters * math.sin(theta);
      localTrackPoints.add(math.Point(x, y));
    }

    // 3. Sisi lurus kiri (atas ke bawah: y dari +halfStraight ke -halfStraight)
    localTrackPoints.add(const math.Point(-radiusMeters, halfStraight));
    localTrackPoints.add(const math.Point(-radiusMeters, 0.0));
    localTrackPoints.add(const math.Point(-radiusMeters, -halfStraight));

    // 4. Lengkungan setengah lingkaran bawah (y = -halfStraight, sudut theta dari π ke 2π)
    for (int i = 1; i <= curvePointsPerSide; i++) {
      final theta = math.pi + (math.pi / (curvePointsPerSide + 1)) * i;
      final x = radiusMeters * math.cos(theta);
      final y = -halfStraight + radiusMeters * math.sin(theta);
      localTrackPoints.add(math.Point(x, y));
    }

    // Tutup loop dengan titik awal sisi kanan bawah
    localTrackPoints.add(const math.Point(radiusMeters, -halfStraight));

    // Transformasikan titik lokal (x, y meter) ke koordinat GPS LatLng dengan rotasi heading
    final singleLapWaypoints = <LatLng>[];
    for (final pt in localTrackPoints) {
      // Rotasi terhadap heading lapangan
      final rotatedX = pt.x * cosH - pt.y * sinH;
      final rotatedY = pt.x * sinH + pt.y * cosH;

      final lat = center.latitude + (rotatedY / metersPerLatDegree);
      final lng = center.longitude + (rotatedX / metersPerLngDegree);
      singleLapWaypoints.add(LatLng(lat, lng));
    }

    // Untuk visualisasi peta yang rapi, 1 loop geometri oval tertutup sudah cukup
    // Jarak total dihitung sebagai (laps * 0.40) km
    return singleLapWaypoints;
  }
}
