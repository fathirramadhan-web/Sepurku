import 'dart:math' as math;

class KrlStation {
  const KrlStation({
    required this.code,
    required this.name,
    required this.lat,
    required this.lon,
    required this.region,
    required this.lines,
    this.facilities = const ['Parkir', 'Tiket', 'Toilet', 'Musala', 'Aksesibel'],
  });

  final String code;
  final String name;
  final double lat;
  final double lon;
  final String region;
  final List<String> lines;
  final List<String> facilities;
}

class KrlLine {
  const KrlLine({
    required this.id,
    required this.label,
    required this.fullName,
    required this.region,
    required this.colorHex,
    required this.stationCodes,
    this.headwayMin = 12,
    this.offPeakHeadwayMin = 18,
    this.firstDepMin = 240, // 04.00
    this.lastDepMin = 1425, // 23.45
    this.avgSpeedKmh = 38.0,
  });

  final String id;
  final String label;
  final String fullName;
  final String region;
  final int colorHex;
  final List<String> stationCodes;
  final int headwayMin;
  final int offPeakHeadwayMin;
  final int firstDepMin;
  final int lastDepMin;
  final double avgSpeedKmh;
}

class KrlDeparture {
  const KrlDeparture({
    required this.lineId,
    required this.lineName,
    required this.colorHex,
    required this.originName,
    required this.destinationName,
    required this.departureTime,
    required this.minutesUntil,
    required this.stopCodes,
  });

  final String lineId;
  final String lineName;
  final int colorHex;
  final String originName;
  final String destinationName;
  final String departureTime;
  final int minutesUntil;
  final List<String> stopCodes;
}

class KrlRouteLeg {
  const KrlRouteLeg({
    required this.lineName,
    required this.direction,
    required this.colorHex,
    required this.fromCode,
    required this.fromName,
    required this.toCode,
    required this.toName,
    required this.departureTime,
    required this.arrivalTime,
    required this.stationCodes,
    required this.km,
  });

  final String lineName;
  final String direction;
  final int colorHex;
  final String fromCode;
  final String fromName;
  final String toCode;
  final String toName;
  final String departureTime;
  final String arrivalTime;
  final List<String> stationCodes;
  final double km;
}

class KrlRouteOption {
  const KrlRouteOption({
    required this.departureTime,
    required this.arrivalTime,
    required this.durationMin,
    required this.minutesUntil,
    required this.transitCount,
    required this.transitStationName,
    required this.km,
    required this.fareRp,
    required this.legs,
  });

  final String departureTime;
  final String arrivalTime;
  final int durationMin;
  final int minutesUntil;
  final int transitCount;
  final String? transitStationName;
  final double km;
  final int fareRp;
  final List<KrlRouteLeg> legs;
}

/// Dataset murni jaringan KRL Commuter Line (Jabodetabek & Yogyakarta–Solo–Palur)
/// beserta jadwal operasional harian deterministik, kalkulator tarif, dan perutean.
class KrlNetwork {
  static const regions = [
    'Jabodetabek',
    'Yogyakarta - Solo',
  ];

  static const Map<String, KrlStation> stations = {
    // ── Lin Bogor & Nambo (Jabodetabek) ──────────────────────────────────────
    'JAKK': KrlStation(code: 'JAKK', name: 'Jakarta Kota', lat: -6.1376, lon: 106.8146, region: 'Jabodetabek', lines: ['Bogor', 'Tanjung Priok']),
    'JYK': KrlStation(code: 'JYK', name: 'Jayakarta', lat: -6.1414, lon: 106.8232, region: 'Jabodetabek', lines: ['Bogor']),
    'MGB': KrlStation(code: 'MGB', name: 'Mangga Besar', lat: -6.1497, lon: 106.8270, region: 'Jabodetabek', lines: ['Bogor']),
    'SW': KrlStation(code: 'SW', name: 'Sawah Besar', lat: -6.1605, lon: 106.8278, region: 'Jabodetabek', lines: ['Bogor']),
    'JU': KrlStation(code: 'JU', name: 'Juanda', lat: -6.1669, lon: 106.8305, region: 'Jabodetabek', lines: ['Bogor']),
    'GDD': KrlStation(code: 'GDD', name: 'Gondangdia', lat: -6.1859, lon: 106.8325, region: 'Jabodetabek', lines: ['Bogor']),
    'CKI': KrlStation(code: 'CKI', name: 'Cikini', lat: -6.1984, lon: 106.8414, region: 'Jabodetabek', lines: ['Bogor']),
    'MRI': KrlStation(code: 'MRI', name: 'Manggarai', lat: -6.2098, lon: 106.8502, region: 'Jabodetabek', lines: ['Bogor', 'Nambo', 'Cikarang']),
    'TEB': KrlStation(code: 'TEB', name: 'Tebet', lat: -6.2261, lon: 106.8583, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'CW': KrlStation(code: 'CW', name: 'Cawang', lat: -6.2426, lon: 106.8587, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'DRN': KrlStation(code: 'DRN', name: 'Duren Kalibata', lat: -6.2554, lon: 106.8551, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'PSMB': KrlStation(code: 'PSMB', name: 'Pasar Minggu Baru', lat: -6.2627, lon: 106.8518, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'PSM': KrlStation(code: 'PSM', name: 'Pasar Minggu', lat: -6.2844, lon: 106.8446, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'TNT': KrlStation(code: 'TNT', name: 'Tanjung Barat', lat: -6.3078, lon: 106.8389, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'LNA': KrlStation(code: 'LNA', name: 'Lenteng Agung', lat: -6.3304, lon: 106.8350, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'UP': KrlStation(code: 'UP', name: 'Universitas Pancasila', lat: -6.3391, lon: 106.8344, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'UI': KrlStation(code: 'UI', name: 'Universitas Indonesia', lat: -6.3606, lon: 106.8317, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'POC': KrlStation(code: 'POC', name: 'Pondok Cina', lat: -6.3690, lon: 106.8322, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'DPB': KrlStation(code: 'DPB', name: 'Depok Baru', lat: -6.3910, lon: 106.8219, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'DP': KrlStation(code: 'DP', name: 'Depok', lat: -6.4049, lon: 106.8173, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'CTA': KrlStation(code: 'CTA', name: 'Citayam', lat: -6.4488, lon: 106.8025, region: 'Jabodetabek', lines: ['Bogor', 'Nambo']),
    'BJD': KrlStation(code: 'BJD', name: 'Bojonggede', lat: -6.4932, lon: 106.7948, region: 'Jabodetabek', lines: ['Bogor']),
    'CLT': KrlStation(code: 'CLT', name: 'Cilebut', lat: -6.5305, lon: 106.8007, region: 'Jabodetabek', lines: ['Bogor']),
    'BOO': KrlStation(code: 'BOO', name: 'Bogor', lat: -6.5957, lon: 106.7905, region: 'Jabodetabek', lines: ['Bogor']),
    'PDRG': KrlStation(code: 'PDRG', name: 'Pondok Rajeg', lat: -6.4622, lon: 106.8351, region: 'Jabodetabek', lines: ['Nambo']),
    'CBN': KrlStation(code: 'CBN', name: 'Cibinong', lat: -6.4648, lon: 106.8520, region: 'Jabodetabek', lines: ['Nambo']),
    'NMO': KrlStation(code: 'NMO', name: 'Nambo', lat: -6.4730, lon: 106.9062, region: 'Jabodetabek', lines: ['Nambo']),

    // ── Lin Cikarang Loop (Jabodetabek) ──────────────────────────────────────
    'CKR': KrlStation(code: 'CKR', name: 'Cikarang', lat: -6.2553, lon: 107.1451, region: 'Jabodetabek', lines: ['Cikarang']),
    'MTM': KrlStation(code: 'MTM', name: 'Metland Telagamurni', lat: -6.2564, lon: 107.1128, region: 'Jabodetabek', lines: ['Cikarang']),
    'CIB': KrlStation(code: 'CIB', name: 'Cibitung', lat: -6.2617, lon: 107.0846, region: 'Jabodetabek', lines: ['Cikarang']),
    'TBN': KrlStation(code: 'TBN', name: 'Tambun', lat: -6.2590, lon: 107.0548, region: 'Jabodetabek', lines: ['Cikarang']),
    'BKST': KrlStation(code: 'BKST', name: 'Bekasi Timur', lat: -6.2454, lon: 107.0188, region: 'Jabodetabek', lines: ['Cikarang']),
    'BKS': KrlStation(code: 'BKS', name: 'Bekasi', lat: -6.2362, lon: 106.9987, region: 'Jabodetabek', lines: ['Cikarang']),
    'KRI': KrlStation(code: 'KRI', name: 'Kranji', lat: -6.2244, lon: 106.9794, region: 'Jabodetabek', lines: ['Cikarang']),
    'CUK': KrlStation(code: 'CUK', name: 'Cakung', lat: -6.2194, lon: 106.9522, region: 'Jabodetabek', lines: ['Cikarang']),
    'KLDB': KrlStation(code: 'KLDB', name: 'Klender Baru', lat: -6.2175, lon: 106.9403, region: 'Jabodetabek', lines: ['Cikarang']),
    'BUA': KrlStation(code: 'BUA', name: 'Buaran', lat: -6.2156, lon: 106.9234, region: 'Jabodetabek', lines: ['Cikarang']),
    'KLD': KrlStation(code: 'KLD', name: 'Klender', lat: -6.2133, lon: 106.8994, region: 'Jabodetabek', lines: ['Cikarang']),
    'JNG': KrlStation(code: 'JNG', name: 'Jatinegara', lat: -6.2150, lon: 106.8703, region: 'Jabodetabek', lines: ['Cikarang']),
    'MTR': KrlStation(code: 'MTR', name: 'Matraman', lat: -6.2116, lon: 106.8599, region: 'Jabodetabek', lines: ['Cikarang']),
    'SUD': KrlStation(code: 'SUD', name: 'Sudirman', lat: -6.2024, lon: 106.8235, region: 'Jabodetabek', lines: ['Cikarang']),
    'BNI': KrlStation(code: 'BNI', name: 'BNI City', lat: -6.2007, lon: 106.8189, region: 'Jabodetabek', lines: ['Cikarang']),
    'KAT': KrlStation(code: 'KAT', name: 'Karet', lat: -6.2009, lon: 106.8159, region: 'Jabodetabek', lines: ['Cikarang']),
    'THB': KrlStation(code: 'THB', name: 'Tanah Abang', lat: -6.1858, lon: 106.8108, region: 'Jabodetabek', lines: ['Cikarang', 'Rangkasbitung']),
    'DU': KrlStation(code: 'DU', name: 'Duri', lat: -6.1553, lon: 106.8012, region: 'Jabodetabek', lines: ['Cikarang', 'Tangerang']),
    'AK': KrlStation(code: 'AK', name: 'Angke', lat: -6.1444, lon: 106.8007, region: 'Jabodetabek', lines: ['Cikarang']),
    'KPB': KrlStation(code: 'KPB', name: 'Kampung Bandan', lat: -6.1325, lon: 106.8286, region: 'Jabodetabek', lines: ['Cikarang', 'Tanjung Priok']),
    'RJW': KrlStation(code: 'RJW', name: 'Rajawali', lat: -6.1451, lon: 106.8369, region: 'Jabodetabek', lines: ['Cikarang']),
    'KMO': KrlStation(code: 'KMO', name: 'Kemayoran', lat: -6.1619, lon: 106.8414, region: 'Jabodetabek', lines: ['Cikarang']),
    'PSE': KrlStation(code: 'PSE', name: 'Pasar Senen', lat: -6.1744, lon: 106.8446, region: 'Jabodetabek', lines: ['Cikarang']),
    'GST': KrlStation(code: 'GST', name: 'Gang Sentiong', lat: -6.1856, lon: 106.8508, region: 'Jabodetabek', lines: ['Cikarang']),
    'KMT': KrlStation(code: 'KMT', name: 'Kramat', lat: -6.1942, lon: 106.8565, region: 'Jabodetabek', lines: ['Cikarang']),
    'POK': KrlStation(code: 'POK', name: 'Pondok Jati', lat: -6.2071, lon: 106.8639, region: 'Jabodetabek', lines: ['Cikarang']),

    // ── Lin Rangkasbitung (Jabodetabek) ──────────────────────────────────────
    'PLM': KrlStation(code: 'PLM', name: 'Palmerah', lat: -6.2074, lon: 106.7975, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'KBY': KrlStation(code: 'KBY', name: 'Kebayoran', lat: -6.2371, lon: 106.7825, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'PDJ': KrlStation(code: 'PDJ', name: 'Pondok Ranji', lat: -6.2775, lon: 106.7445, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'JMU': KrlStation(code: 'JMU', name: 'Jurangmangu', lat: -6.2889, lon: 106.7290, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'SDM': KrlStation(code: 'SDM', name: 'Sudimara', lat: -6.2974, lon: 106.7124, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'RU': KrlStation(code: 'RU', name: 'Rawa Buntu', lat: -6.3144, lon: 106.6761, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'SRP': KrlStation(code: 'SRP', name: 'Serpong', lat: -6.3204, lon: 106.6656, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'CSK': KrlStation(code: 'CSK', name: 'Cisauk', lat: -6.3247, lon: 106.6412, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'CC': KrlStation(code: 'CC', name: 'Cicayur', lat: -6.3263, lon: 106.6152, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'PRP': KrlStation(code: 'PRP', name: 'Parung Panjang', lat: -6.3446, lon: 106.5698, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'CJT': KrlStation(code: 'CJT', name: 'Cilejit', lat: -6.3474, lon: 106.5082, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'DAR': KrlStation(code: 'DAR', name: 'Daru', lat: -6.3372, lon: 106.4730, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'TEJ': KrlStation(code: 'TEJ', name: 'Tenjo', lat: -6.3270, lon: 106.4472, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'TGS': KrlStation(code: 'TGS', name: 'Tigaraksa', lat: -6.3257, lon: 106.4150, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'CKY': KrlStation(code: 'CKY', name: 'Cikoya', lat: -6.3282, lon: 106.3920, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'MJ': KrlStation(code: 'MJ', name: 'Maja', lat: -6.3340, lon: 106.3660, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'CTR': KrlStation(code: 'CTR', name: 'Citeras', lat: -6.3461, lon: 106.3175, region: 'Jabodetabek', lines: ['Rangkasbitung']),
    'RK': KrlStation(code: 'RK', name: 'Rangkasbitung', lat: -6.3526, lon: 106.2512, region: 'Jabodetabek', lines: ['Rangkasbitung']),

    // ── Lin Tangerang (Jabodetabek) ──────────────────────────────────────────
    'GRG': KrlStation(code: 'GRG', name: 'Grogol', lat: -6.1619, lon: 106.7888, region: 'Jabodetabek', lines: ['Tangerang']),
    'PSG': KrlStation(code: 'PSG', name: 'Pesing', lat: -6.1611, lon: 106.7717, region: 'Jabodetabek', lines: ['Tangerang']),
    'TKO': KrlStation(code: 'TKO', name: 'Taman Kota', lat: -6.1558, lon: 106.7556, region: 'Jabodetabek', lines: ['Tangerang']),
    'BOI': KrlStation(code: 'BOI', name: 'Bojong Indah', lat: -6.1597, lon: 106.7365, region: 'Jabodetabek', lines: ['Tangerang']),
    'RW': KrlStation(code: 'RW', name: 'Rawa Buaya', lat: -6.1631, lon: 106.7235, region: 'Jabodetabek', lines: ['Tangerang']),
    'KDS': KrlStation(code: 'KDS', name: 'Kalideres', lat: -6.1656, lon: 106.7037, region: 'Jabodetabek', lines: ['Tangerang']),
    'PI': KrlStation(code: 'PI', name: 'Poris', lat: -6.1691, lon: 106.6780, region: 'Jabodetabek', lines: ['Tangerang']),
    'BPR': KrlStation(code: 'BPR', name: 'Batuceper', lat: -6.1714, lon: 106.6657, region: 'Jabodetabek', lines: ['Tangerang']),
    'TTI': KrlStation(code: 'TTI', name: 'Tanah Tinggi', lat: -6.1749, lon: 106.6476, region: 'Jabodetabek', lines: ['Tangerang']),
    'TNG': KrlStation(code: 'TNG', name: 'Tangerang', lat: -6.1772, lon: 106.6322, region: 'Jabodetabek', lines: ['Tangerang']),

    // ── Lin Tanjung Priok (Jabodetabek) ──────────────────────────────────────
    'AC': KrlStation(code: 'AC', name: 'Ancol', lat: -6.1268, lon: 106.8427, region: 'Jabodetabek', lines: ['Tanjung Priok']),
    'TPK': KrlStation(code: 'TPK', name: 'Tanjung Priok', lat: -6.1105, lon: 106.8814, region: 'Jabodetabek', lines: ['Tanjung Priok']),

    // ── KRL Yogyakarta – Solo – Palur ────────────────────────────────────────
    'YK': KrlStation(code: 'YK', name: 'Yogyakarta', lat: -7.7892, lon: 110.3635, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'LPN': KrlStation(code: 'LPN', name: 'Lempuyangan', lat: -7.7901, lon: 110.3753, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'MGW': KrlStation(code: 'MGW', name: 'Maguwo', lat: -7.7834, lon: 110.4357, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'BBN': KrlStation(code: 'BBN', name: 'Brambanan', lat: -7.7557, lon: 110.4892, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'SWT': KrlStation(code: 'SWT', name: 'Srowot', lat: -7.7289, lon: 110.5567, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'KT': KrlStation(code: 'KT', name: 'Klaten', lat: -7.7124, lon: 110.6030, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'CE': KrlStation(code: 'CE', name: 'Ceper', lat: -7.6725, lon: 110.6808, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'DL': KrlStation(code: 'DL', name: 'Delanggu', lat: -7.6214, lon: 110.7032, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'GW': KrlStation(code: 'GW', name: 'Gawok', lat: -7.5897, lon: 110.7450, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'PWS': KrlStation(code: 'PWS', name: 'Purwosari', lat: -7.5646, lon: 110.7906, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'SLO': KrlStation(code: 'SLO', name: 'Solo Balapan', lat: -7.5566, lon: 110.8215, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'SK': KrlStation(code: 'SK', name: 'Solo Jebres', lat: -7.5647, lon: 110.8384, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
    'PL': KrlStation(code: 'PL', name: 'Palur', lat: -7.5698, lon: 110.8712, region: 'Yogyakarta - Solo', lines: ['Yogya-Solo']),
  };

  static const List<KrlLine> lines = [
    KrlLine(
      id: 'Bogor',
      label: 'Bogor',
      fullName: 'Commuter Line Bogor',
      region: 'Jabodetabek',
      colorHex: 0xFFE53935,
      stationCodes: [
        'BOO', 'CLT', 'BJD', 'CTA', 'DP', 'DPB', 'POC', 'UI', 'UP', 'LNA', 'TNT',
        'PSM', 'PSMB', 'DRN', 'CW', 'TEB', 'MRI', 'CKI', 'GDD', 'JU', 'SW', 'MGB', 'JYK', 'JAKK',
      ],
      headwayMin: 6,
      offPeakHeadwayMin: 10,
      firstDepMin: 240, // 04.00
      lastDepMin: 1410, // 23.30
      avgSpeedKmh: 40.0,
    ),
    KrlLine(
      id: 'Nambo',
      label: 'Nambo',
      fullName: 'Commuter Line Bogor (Nambo)',
      region: 'Jabodetabek',
      colorHex: 0xFFB71C1C,
      stationCodes: [
        'NMO', 'CBN', 'PDRG', 'CTA', 'DP', 'DPB', 'POC', 'UI', 'UP', 'LNA', 'TNT',
        'PSM', 'PSMB', 'DRN', 'CW', 'TEB', 'MRI',
      ],
      headwayMin: 40,
      offPeakHeadwayMin: 60,
      firstDepMin: 285, // 04.45
      lastDepMin: 1305, // 21.45
      avgSpeedKmh: 38.0,
    ),
    KrlLine(
      id: 'Cikarang',
      label: 'Cikarang',
      fullName: 'Commuter Line Cikarang Loop',
      region: 'Jabodetabek',
      colorHex: 0xFF0288D1,
      stationCodes: [
        'CKR', 'MTM', 'CIB', 'TBN', 'BKST', 'BKS', 'KRI', 'CUK', 'KLDB', 'BUA', 'KLD',
        'JNG', 'MTR', 'MRI', 'SUD', 'BNI', 'KAT', 'THB', 'DU', 'AK', 'KPB', 'RJW', 'KMO',
        'PSE', 'GST', 'KMT', 'POK',
      ],
      headwayMin: 8,
      offPeakHeadwayMin: 14,
      firstDepMin: 245, // 04.05
      lastDepMin: 1415, // 23.35
      avgSpeedKmh: 39.0,
    ),
    KrlLine(
      id: 'Rangkasbitung',
      label: 'Rangkasbitung',
      fullName: 'Commuter Line Rangkasbitung',
      region: 'Jabodetabek',
      colorHex: 0xFF558B2F,
      stationCodes: [
        'THB', 'PLM', 'KBY', 'PDJ', 'JMU', 'SDM', 'RU', 'SRP', 'CSK', 'CC',
        'PRP', 'CJT', 'DAR', 'TEJ', 'TGS', 'CKY', 'MJ', 'CTR', 'RK',
      ],
      headwayMin: 10,
      offPeakHeadwayMin: 16,
      firstDepMin: 240, // 04.00
      lastDepMin: 1405, // 23.25
      avgSpeedKmh: 45.0,
    ),
    KrlLine(
      id: 'Tangerang',
      label: 'Tangerang',
      fullName: 'Commuter Line Tangerang',
      region: 'Jabodetabek',
      colorHex: 0xFF8D6E63,
      stationCodes: ['DU', 'GRG', 'PSG', 'TKO', 'BOI', 'RW', 'KDS', 'PI', 'BPR', 'TTI', 'TNG'],
      headwayMin: 15,
      offPeakHeadwayMin: 22,
      firstDepMin: 255, // 04.15
      lastDepMin: 1390, // 23.10
      avgSpeedKmh: 38.0,
    ),
    KrlLine(
      id: 'Tanjung Priok',
      label: 'Priok',
      fullName: 'Commuter Line Tanjung Priok',
      region: 'Jabodetabek',
      colorHex: 0xFFAD1457,
      stationCodes: ['JAKK', 'KPB', 'AC', 'TPK'],
      headwayMin: 20,
      offPeakHeadwayMin: 30,
      firstDepMin: 300, // 05.00
      lastDepMin: 1350, // 22.30
      avgSpeedKmh: 36.0,
    ),
    KrlLine(
      id: 'Yogya-Solo',
      label: 'Yogya-Solo',
      fullName: 'KRL Yogyakarta – Solo – Palur',
      region: 'Yogyakarta - Solo',
      colorHex: 0xFFD81B60,
      stationCodes: ['YK', 'LPN', 'MGW', 'BBN', 'SWT', 'KT', 'CE', 'DL', 'GW', 'PWS', 'SLO', 'SK', 'PL'],
      headwayMin: 50,
      offPeakHeadwayMin: 65,
      firstDepMin: 305, // 05.05
      lastDepMin: 1355, // 22.35
      avgSpeedKmh: 52.0,
    ),
  ];

  /// Tarif resmi KRL: Rp3.000 untuk 25 km pertama (KRL Jabodetabek) / flat Rp8.000 (Yogya-Solo).
  static int officialKrlFare(double km, {String? region}) {
    if (region == 'Yogyakarta - Solo') return 8000;
    if (km <= 25.0) return 3000;
    final extra = ((km - 25.0) / 10.0).ceil();
    return 3000 + extra * 1000;
  }

  static double distanceKm(KrlStation a, KrlStation b) {
    const r = 6371.0;
    final dLat = (b.lat - a.lat) * math.pi / 180;
    final dLon = (b.lon - a.lon) * math.pi / 180;
    final lat1 = a.lat * math.pi / 180;
    final lat2 = b.lat * math.pi / 180;
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
    return 2 * r * math.asin(math.sqrt(h)) * 1.18;
  }

  static double _segmentTrackKm(List<String> codes) {
    if (codes.length < 2) return 0;
    var sum = 0.0;
    for (var i = 0; i < codes.length - 1; i++) {
      final a = stations[codes[i]];
      final b = stations[codes[i + 1]];
      if (a != null && b != null) sum += distanceKm(a, b);
    }
    return math.max(1.8, sum);
  }

  static int _segmentDurationMin(KrlLine line, List<String> codes) {
    if (codes.length < 2) return 3;
    final km = _segmentTrackKm(codes);
    final runMin = (km / line.avgSpeedKmh * 60.0).round();
    final dwellMin = ((codes.length - 1) * 1.1).round();
    return math.max(3, runMin + dwellMin);
  }

  static List<int> _terminusDepartures(KrlLine line, {int directionShiftMin = 0}) {
    final out = <int>[];
    var m = line.firstDepMin + directionShiftMin;
    while (m <= line.lastDepMin + 20) {
      out.add(m);
      final isMorningPeak = m >= 360 && m <= 540; // 06.00-09.00
      final isEveningPeak = m >= 990 && m <= 1170; // 16.30-19.30
      m += (isMorningPeak || isEveningPeak) ? line.headwayMin : line.offPeakHeadwayMin;
    }
    return out;
  }

  /// Menghasilkan daftar menit keberangkatan harian tetap di stasiun `stationCode` pada `line`.
  static List<int> _stationScheduleMinutes(
    KrlLine line,
    String stationCode, {
    required bool forward,
  }) {
    final idx = line.stationCodes.indexOf(stationCode);
    if (idx < 0) return const [];
    final prefix = forward
        ? line.stationCodes.sublist(0, idx + 1)
        : line.stationCodes.sublist(idx).reversed.toList();
    final offsetFromTerminus = prefix.length <= 1 ? 0 : _segmentDurationMin(line, prefix);
    final dirShift = forward ? 0 : (line.headwayMin ~/ 2);
    return [
      for (final t in _terminusDepartures(line, directionShiftMin: dirShift))
        (t + offsetFromTerminus) % 1440,
    ];
  }

  static List<({int depMin, int waitMin})> _upcomingScheduleDepartures(
    KrlLine line,
    String stationCode, {
    required bool forward,
    required int fromMinOfDay,
    int count = 4,
  }) {
    final daily = _stationScheduleMinutes(line, stationCode, forward: forward);
    if (daily.isEmpty) return const [];
    final sortedDaily = [...daily]..sort();
    final hits = <({int depMin, int waitMin})>[];
    for (final d in sortedDaily) {
      if (d >= fromMinOfDay) {
        hits.add((depMin: d, waitMin: d - fromMinOfDay));
      }
    }
    if (hits.length < count) {
      // Bungkus ke jadwal pertama esok hari bila keberangkatan hari ini sudah berakhir/tinggal sedikit.
      for (final d in sortedDaily) {
        hits.add((depMin: d, waitMin: (d + 1440) - fromMinOfDay));
        if (hits.length >= count + 2) break;
      }
    }
    hits.sort((a, b) => a.waitMin.compareTo(b.waitMin));
    return hits.take(count).toList();
  }

  /// Menghasilkan semua kandidat segmen lintasan dari `fromCode` ke `toCode` pada `line`
  /// (termasuk jalur pintas melingkar POK <-> JNG pada Lin Cikarang Loop).
  static List<({List<String> codes, bool forward})> _lineSegmentCandidates(
    KrlLine line,
    String fromCode,
    String toCode,
  ) {
    final i = line.stationCodes.indexOf(fromCode);
    final j = line.stationCodes.indexOf(toCode);
    if (i < 0 || j < 0 || i == j) return const [];

    final forward = i < j;
    final direct = forward
        ? line.stationCodes.sublist(i, j + 1)
        : line.stationCodes.sublist(j, i + 1).reversed.toList();
    final out = <({List<String> codes, bool forward})>[
      (codes: direct, forward: forward),
    ];

    if (line.id == 'Cikarang') {
      const jngIdx = 11; // JNG pada Cikarang Loop (JNG..POK adalah lintasan lingkar)
      if (i >= jngIdx && j >= jngIdx) {
        // Kedua stasiun di dalam lingkar: cek arah sebaliknya melalui batas POK <-> JNG
        final wrapped = forward
            ? [
                ...line.stationCodes.sublist(jngIdx, i + 1).reversed,
                ...line.stationCodes.sublist(j).reversed,
              ]
            : [
                ...line.stationCodes.sublist(i),
                ...line.stationCodes.sublist(jngIdx, j + 1),
              ];
        if (wrapped.length < direct.length) {
          out.add((codes: wrapped, forward: !forward));
        }
      } else if (i < jngIdx && j > jngIdx) {
        // Mis. BKS -> JNG -> POK -> PSE (berangkat dari BKS arah JNG: forward = true)
        final wrapped = [
          ...line.stationCodes.sublist(i, jngIdx + 1),
          ...line.stationCodes.sublist(j).reversed,
        ];
        if (wrapped.length < direct.length) {
          out.add((codes: wrapped, forward: true));
        }
      } else if (i > jngIdx && j < jngIdx) {
        // Mis. PSE -> POK -> JNG -> BKS (berangkat dari PSE arah POK: forward = true)
        final wrapped = [
          ...line.stationCodes.sublist(i),
          ...line.stationCodes.sublist(j, jngIdx + 1).reversed,
        ];
        if (wrapped.length < direct.length) {
          out.add((codes: wrapped, forward: true));
        }
      }
    }
    return out;
  }

  static ({List<String> codes, bool forward}) _bestLineSegment(
    KrlLine line,
    String fromCode,
    String toCode,
  ) {
    final cands = _lineSegmentCandidates(line, fromCode, toCode);
    cands.sort((a, b) => a.codes.length.compareTo(b.codes.length));
    return cands.first;
  }

  static String fmtDotTime(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

  static String fmtMinutesUntil(int min) {
    if (min <= 1) return 'Sebentar lagi';
    if (min < 60) return '$min mnt lagi';
    final j = min ~/ 60;
    final m = min % 60;
    return m == 0 ? '$j j lagi' : '$j j $m mnt lagi';
  }

  static List<KrlDeparture> nextDepartures(String stationCode, {int count = 12, DateTime? baseTime}) {
    final st = stations[stationCode] ?? stations['BOO']!;
    final now = baseTime ?? DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final matchingLines = lines.where((l) => l.stationCodes.contains(st.code)).toList();
    if (matchingLines.isEmpty) return [];

    final candidates = <({KrlDeparture dep, int waitMin})>[];
    for (final line in matchingLines) {
      final idx = line.stationCodes.indexOf(st.code);
      final directions = <bool>[];
      if (idx < line.stationCodes.length - 1) directions.add(true);
      if (idx > 0) directions.add(false);

      for (final forward in directions) {
        final destCode = forward ? line.stationCodes.last : line.stationCodes.first;
        final destName = stations[destCode]?.name ?? destCode;
        final stopSubset = forward
            ? line.stationCodes.sublist(idx)
            : line.stationCodes.sublist(0, idx + 1).reversed.toList();
        final ups = _upcomingScheduleDepartures(
          line,
          st.code,
          forward: forward,
          fromMinOfDay: nowMin,
          count: 8,
        );
        for (final u in ups) {
          final depDt = DateTime(now.year, now.month, now.day, now.hour, now.minute)
              .add(Duration(minutes: u.waitMin));
          candidates.add((
            waitMin: u.waitMin,
            dep: KrlDeparture(
              lineId: line.id,
              lineName: line.fullName,
              colorHex: line.colorHex,
              originName: st.name,
              destinationName: destName,
              departureTime: fmtDotTime(depDt),
              minutesUntil: u.waitMin,
              stopCodes: stopSubset,
            ),
          ));
        }
      }
    }

    candidates.sort((a, b) => a.waitMin.compareTo(b.waitMin));
    return candidates.take(count).map((e) => e.dep).toList();
  }

  static List<KrlLine> _matchingLinesSorted(String a, String b) {
    final matching = lines.where((l) => l.stationCodes.contains(a) && l.stationCodes.contains(b)).toList();
    matching.sort((x, y) {
      final lenDiff = _bestLineSegment(x, a, b).codes.length.compareTo(_bestLineSegment(y, a, b).codes.length);
      if (lenDiff != 0) return lenDiff;
      return x.headwayMin.compareTo(y.headwayMin);
    });
    return matching;
  }

  /// Cari rute KRL (langsung, 1x transit, atau fallback 2x transit antar hub Jabodetabek).
  static List<KrlRouteOption> searchKrlRoutes(
    String fromCode,
    String toCode, {
    DateTime? baseTime,
  }) {
    final fromSt = stations[fromCode];
    final toSt = stations[toCode];
    if (fromSt == null || toSt == null || fromCode == toCode) return [];

    final start = baseTime ?? DateTime.now();
    final refMin = start.hour * 60 + start.minute;
    final options = <KrlRouteOption>[];

    // 1. Evaluasi semua jalur langsung (termasuk lintasan pendek Cikarang Loop).
    final directLines =
        lines.where((l) => l.stationCodes.contains(fromCode) && l.stationCodes.contains(toCode)).toList();

    for (final line in directLines) {
      for (final seg in _lineSegmentCandidates(line, fromCode, toCode)) {
        final segCodes = seg.codes;
        final forward = seg.forward;
        final km = double.parse(_segmentTrackKm(segCodes).toStringAsFixed(1));
        final durMin = _segmentDurationMin(line, segCodes);
        final dirName = stations[forward ? line.stationCodes.last : line.stationCodes.first]?.name ?? '';

        final ups = _upcomingScheduleDepartures(
          line,
          fromCode,
          forward: forward,
          fromMinOfDay: refMin,
          count: 4,
        );
        for (final u in ups) {
          final dep = start.add(Duration(minutes: u.waitMin));
          final arr = dep.add(Duration(minutes: durMin));
          options.add(KrlRouteOption(
            departureTime: fmtDotTime(dep),
            arrivalTime: fmtDotTime(arr),
            durationMin: durMin,
            minutesUntil: u.waitMin,
            transitCount: 0,
            transitStationName: null,
            km: km,
            fareRp: officialKrlFare(km, region: fromSt.region),
            legs: [
              KrlRouteLeg(
                lineName: line.fullName,
                direction: 'arah $dirName',
                colorHex: line.colorHex,
                fromCode: fromCode,
                fromName: fromSt.name,
                toCode: toCode,
                toName: toSt.name,
                departureTime: fmtDotTime(dep),
                arrivalTime: fmtDotTime(arr),
                stationCodes: segCodes,
                km: km,
              ),
            ],
          ));
        }
      }
    }

    if (options.isNotEmpty) {
      options.sort((a, b) {
        final arrDiff = (a.minutesUntil + a.durationMin).compareTo(b.minutesUntil + b.durationMin);
        if (arrDiff != 0) return arrDiff;
        return a.km.compareTo(b.km);
      });
      // Deduplicate jika dua jalur memiliki jam berangkat & durasi sama persis.
      final seen = <String>{};
      final deduped = <KrlRouteOption>[];
      for (final o in options) {
        final key = '${o.departureTime}_${o.arrivalTime}_${o.legs.first.lineName}';
        if (seen.add(key)) deduped.add(o);
      }
      return deduped.take(6).toList();
    }

    // 2. Evaluasi seluruh hub transit resmi di Jabodetabek (termasuk JAKK untuk Lin Tanjung Priok <-> Bogor).
    const hubs = ['MRI', 'THB', 'DU', 'KPB', 'JNG', 'CTA', 'JAKK'];
    const minWalkMin = 4;

    for (final hubCode in hubs) {
      if (hubCode == fromCode || hubCode == toCode) continue;
      final l1 = _matchingLinesSorted(fromCode, hubCode);
      final l2 = _matchingLinesSorted(hubCode, toCode);
      if (l1.isEmpty || l2.isEmpty) continue;

      final line1 = l1.first;
      final line2 = l2.first;
      final hubSt = stations[hubCode]!;
      final s1 = _bestLineSegment(line1, fromCode, hubCode);
      final s2 = _bestLineSegment(line2, hubCode, toCode);

      final km1 = double.parse(_segmentTrackKm(s1.codes).toStringAsFixed(1));
      final km2 = double.parse(_segmentTrackKm(s2.codes).toStringAsFixed(1));
      final totalKm = double.parse((km1 + km2).toStringAsFixed(1));
      final d1 = _segmentDurationMin(line1, s1.codes);
      final d2 = _segmentDurationMin(line2, s2.codes);
      final dir1 = stations[s1.forward ? line1.stationCodes.last : line1.stationCodes.first]?.name ?? '';
      final dir2 = stations[s2.forward ? line2.stationCodes.last : line2.stationCodes.first]?.name ?? '';

      final leg1Ups = _upcomingScheduleDepartures(
        line1,
        fromCode,
        forward: s1.forward,
        fromMinOfDay: refMin,
        count: 3,
      );

      for (final u1 in leg1Ups) {
        final dep1 = start.add(Duration(minutes: u1.waitMin));
        final arr1 = dep1.add(Duration(minutes: d1));
        final arr1MinOfDay = (refMin + u1.waitMin + d1) % 1440;
        final leg2Ups = _upcomingScheduleDepartures(
          line2,
          hubCode,
          forward: s2.forward,
          fromMinOfDay: (arr1MinOfDay + minWalkMin) % 1440,
          count: 1,
        );
        if (leg2Ups.isEmpty) continue;
        final transitWait = minWalkMin + leg2Ups.first.waitMin;
        final dep2 = arr1.add(Duration(minutes: transitWait));
        final arr2 = dep2.add(Duration(minutes: d2));
        final totalDur = d1 + transitWait + d2;

        options.add(KrlRouteOption(
          departureTime: fmtDotTime(dep1),
          arrivalTime: fmtDotTime(arr2),
          durationMin: totalDur,
          minutesUntil: u1.waitMin,
          transitCount: 1,
          transitStationName: hubSt.name,
          km: totalKm,
          fareRp: officialKrlFare(totalKm, region: fromSt.region),
          legs: [
            KrlRouteLeg(
              lineName: line1.fullName,
              direction: 'arah $dir1',
              colorHex: line1.colorHex,
              fromCode: fromCode,
              fromName: fromSt.name,
              toCode: hubCode,
              toName: hubSt.name,
              departureTime: fmtDotTime(dep1),
              arrivalTime: fmtDotTime(arr1),
              stationCodes: s1.codes,
              km: km1,
            ),
            KrlRouteLeg(
              lineName: line2.fullName,
              direction: 'arah $dir2',
              colorHex: line2.colorHex,
              fromCode: hubCode,
              fromName: hubSt.name,
              toCode: toCode,
              toName: toSt.name,
              departureTime: fmtDotTime(dep2),
              arrivalTime: fmtDotTime(arr2),
              stationCodes: s2.codes,
              km: km2,
            ),
          ],
        ));
      }
    }

    if (options.isNotEmpty) {
      options.sort((a, b) {
        final arrDiff = (a.minutesUntil + a.durationMin).compareTo(b.minutesUntil + b.durationMin);
        if (arrDiff != 0) return arrDiff;
        return a.km.compareTo(b.km);
      });
      return options.take(6).toList();
    }

    // 3. Fallback 2x transit (mis. Bogor -> MRI -> THB -> Rangkasbitung atau Bogor -> MRI -> DU -> Tangerang).
    for (final h1 in hubs) {
      if (h1 == fromCode || h1 == toCode) continue;
      final l1 = _matchingLinesSorted(fromCode, h1);
      if (l1.isEmpty) continue;
      for (final h2 in hubs) {
        if (h2 == fromCode || h2 == toCode || h2 == h1) continue;
        final l2 = _matchingLinesSorted(h1, h2);
        final l3 = _matchingLinesSorted(h2, toCode);
        if (l2.isEmpty || l3.isEmpty) continue;

        final line1 = l1.first;
        final line2 = l2.first;
        final line3 = l3.first;
        final h1St = stations[h1]!;
        final h2St = stations[h2]!;
        final s1 = _bestLineSegment(line1, fromCode, h1);
        final s2 = _bestLineSegment(line2, h1, h2);
        final s3 = _bestLineSegment(line3, h2, toCode);

        final km1 = double.parse(_segmentTrackKm(s1.codes).toStringAsFixed(1));
        final km2 = double.parse(_segmentTrackKm(s2.codes).toStringAsFixed(1));
        final km3 = double.parse(_segmentTrackKm(s3.codes).toStringAsFixed(1));
        final totalKm = double.parse((km1 + km2 + km3).toStringAsFixed(1));
        final d1 = _segmentDurationMin(line1, s1.codes);
        final d2 = _segmentDurationMin(line2, s2.codes);
        final d3 = _segmentDurationMin(line3, s3.codes);
        final dir1 = stations[s1.forward ? line1.stationCodes.last : line1.stationCodes.first]?.name ?? '';
        final dir2 = stations[s2.forward ? line2.stationCodes.last : line2.stationCodes.first]?.name ?? '';
        final dir3 = stations[s3.forward ? line3.stationCodes.last : line3.stationCodes.first]?.name ?? '';

        final leg1Ups = _upcomingScheduleDepartures(
          line1,
          fromCode,
          forward: s1.forward,
          fromMinOfDay: refMin,
          count: 2,
        );
        for (final u1 in leg1Ups) {
          final dep1 = start.add(Duration(minutes: u1.waitMin));
          final arr1 = dep1.add(Duration(minutes: d1));
          final arr1Min = (refMin + u1.waitMin + d1) % 1440;
          final leg2Ups = _upcomingScheduleDepartures(
            line2,
            h1,
            forward: s2.forward,
            fromMinOfDay: (arr1Min + minWalkMin) % 1440,
            count: 1,
          );
          if (leg2Ups.isEmpty) continue;
          final wait1 = minWalkMin + leg2Ups.first.waitMin;
          final dep2 = arr1.add(Duration(minutes: wait1));
          final arr2 = dep2.add(Duration(minutes: d2));
          final arr2Min = (arr1Min + wait1 + d2) % 1440;

          final leg3Ups = _upcomingScheduleDepartures(
            line3,
            h2,
            forward: s3.forward,
            fromMinOfDay: (arr2Min + minWalkMin) % 1440,
            count: 1,
          );
          if (leg3Ups.isEmpty) continue;
          final wait2 = minWalkMin + leg3Ups.first.waitMin;
          final dep3 = arr2.add(Duration(minutes: wait2));
          final arr3 = dep3.add(Duration(minutes: d3));
          final totalDur = d1 + wait1 + d2 + wait2 + d3;

          options.add(KrlRouteOption(
            departureTime: fmtDotTime(dep1),
            arrivalTime: fmtDotTime(arr3),
            durationMin: totalDur,
            minutesUntil: u1.waitMin,
            transitCount: 2,
            transitStationName: '${h1St.name} & ${h2St.name}',
            km: totalKm,
            fareRp: officialKrlFare(totalKm, region: fromSt.region),
            legs: [
              KrlRouteLeg(
                lineName: line1.fullName,
                direction: 'arah $dir1',
                colorHex: line1.colorHex,
                fromCode: fromCode,
                fromName: fromSt.name,
                toCode: h1,
                toName: h1St.name,
                departureTime: fmtDotTime(dep1),
                arrivalTime: fmtDotTime(arr1),
                stationCodes: s1.codes,
                km: km1,
              ),
              KrlRouteLeg(
                lineName: line2.fullName,
                direction: 'arah $dir2',
                colorHex: line2.colorHex,
                fromCode: h1,
                fromName: h1St.name,
                toCode: h2,
                toName: h2St.name,
                departureTime: fmtDotTime(dep2),
                arrivalTime: fmtDotTime(arr2),
                stationCodes: s2.codes,
                km: km2,
              ),
              KrlRouteLeg(
                lineName: line3.fullName,
                direction: 'arah $dir3',
                colorHex: line3.colorHex,
                fromCode: h2,
                fromName: h2St.name,
                toCode: toCode,
                toName: toSt.name,
                departureTime: fmtDotTime(dep3),
                arrivalTime: fmtDotTime(arr3),
                stationCodes: s3.codes,
                km: km3,
              ),
            ],
          ));
        }
      }
    }

    if (options.isNotEmpty) {
      options.sort((a, b) {
        final arrDiff = (a.minutesUntil + a.durationMin).compareTo(b.minutesUntil + b.durationMin);
        if (arrDiff != 0) return arrDiff;
        return a.km.compareTo(b.km);
      });
      return options.take(6).toList();
    }

    // Tidak ada koneksi KRL langsung/transit (mis. beda pulau/jaringan Jabodetabek <-> Yogya-Solo).
    return const [];
  }
}
