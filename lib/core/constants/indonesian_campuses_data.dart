import 'dummy_data.dart';

/// Metadata kampus Indonesia untuk pencarian cepat, chip populer, dan daftar per kota.
class IndonesianCampusEntry {
  final DestinationTarget target;
  final String shortLabel;
  final String cityGroup;
  final List<String> aliases;
  final bool isPopular;

  const IndonesianCampusEntry({
    required this.target,
    required this.shortLabel,
    required this.cityGroup,
    this.aliases = const [],
    this.isPopular = false,
  });

  bool matchesQuery(String lowerQuery) {
    if (target.name.toLowerCase().contains(lowerQuery)) return true;
    if (shortLabel.toLowerCase().contains(lowerQuery)) return true;
    if (target.city.toLowerCase().contains(lowerQuery)) return true;
    if (target.address.toLowerCase().contains(lowerQuery)) return true;
    for (final alias in aliases) {
      if (alias.toLowerCase().contains(lowerQuery)) return true;
    }
    return false;
  }
}

/// Katalog kampus populer dan kampus berdasarkan kota di seluruh Indonesia.
class IndonesianCampusesData {
  IndonesianCampusesData._();

  static const List<IndonesianCampusEntry> allCampuses = [
    // Aceh
    IndonesianCampusEntry(
      shortLabel: 'USK Aceh',
      cityGroup: 'Aceh',
      aliases: ['usk', 'unsyiah', 'syiah kuala', 'banda aceh'],
      target: DestinationTarget(
        id: 'usk_aceh',
        name: 'Universitas Syiah Kuala (USK)',
        address: 'Jl. Teuku Nyak Arief, Kopelma Darussalam',
        city: 'Banda Aceh',
        latitude: 5.571700,
        longitude: 95.367900,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UIN Ar-Raniry',
      cityGroup: 'Aceh',
      aliases: ['uin ar raniry', 'uin aceh', 'darussalam'],
      target: DestinationTarget(
        id: 'uin_arraniry',
        name: 'UIN Ar-Raniry Banda Aceh',
        address: 'Jl. Syeikh Abdul Rauf, Kopelma Darussalam',
        city: 'Banda Aceh',
        latitude: 5.573400,
        longitude: 95.365800,
      ),
    ),

    // Bali
    IndonesianCampusEntry(
      shortLabel: 'UNUD Jimbaran',
      cityGroup: 'Bali',
      aliases: ['unud', 'udayana', 'jimbaran', 'bali'],
      target: DestinationTarget(
        id: 'unud_bali',
        name: 'Universitas Udayana (UNUD Jimbaran)',
        address: 'Jl. Kampus Udayana, Jimbaran, Kuta Selatan',
        city: 'Bali',
        latitude: -8.798100,
        longitude: 115.170600,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNUD Sudirman',
      cityGroup: 'Bali',
      aliases: ['unud denpasar', 'udayana sudirman'],
      target: DestinationTarget(
        id: 'unud_sudirman',
        name: 'Universitas Udayana (Kampus Sudirman)',
        address: 'Jl. P.B. Sudirman, Dangin Puri Klod',
        city: 'Denpasar, Bali',
        latitude: -8.674300,
        longitude: 115.219400,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'ISI Denpasar',
      cityGroup: 'Bali',
      aliases: ['isi bali', 'institut seni indonesia denpasar'],
      target: DestinationTarget(
        id: 'isi_denpasar',
        name: 'Institut Seni Indonesia (ISI) Denpasar',
        address: 'Jl. Nusa Indah, Sumerta, Denpasar Timur',
        city: 'Denpasar, Bali',
        latitude: -8.654500,
        longitude: 115.231400,
      ),
    ),

    // Bandung
    IndonesianCampusEntry(
      shortLabel: 'ITB',
      cityGroup: 'Bandung',
      isPopular: true,
      aliases: ['itb', 'ganesha', 'institut teknologi bandung'],
      target: DestinationTarget(
        id: 'itb_bandung',
        name: 'Institut Teknologi Bandung (ITB)',
        address: 'Jl. Ganesa No. 10, Coblong',
        city: 'Bandung',
        latitude: -6.891500,
        longitude: 107.610700,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNPAD Jatinangor',
      cityGroup: 'Bandung',
      isPopular: true,
      aliases: ['unpad', 'jatinangor', 'padjadjaran'],
      target: DestinationTarget(
        id: 'unpad_jatinangor',
        name: 'Universitas Padjadjaran (UNPAD)',
        address: 'Jl. Raya Bandung Sumedang KM. 21, Jatinangor',
        city: 'Sumedang / Bandung',
        latitude: -6.927200,
        longitude: 107.774500,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'Telkom Univ',
      cityGroup: 'Bandung',
      aliases: ['telkom', 'tel-u', 'telu', 'bojongsoang'],
      target: DestinationTarget(
        id: 'telkom_univ',
        name: 'Telkom University Bandung',
        address: 'Jl. Telekomunikasi No. 1, Bojongsoang',
        city: 'Bandung',
        latitude: -6.974400,
        longitude: 107.630300,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UPI Bandung',
      cityGroup: 'Bandung',
      aliases: ['upi setiabudi', 'upi bandung', 'pendidikan indonesia'],
      target: DestinationTarget(
        id: 'upi_bandung',
        name: 'Universitas Pendidikan Indonesia (UPI Bandung)',
        address: 'Jl. Dr. Setiabudi No. 229, Isola, Sukasari',
        city: 'Bandung',
        latitude: -6.861400,
        longitude: 107.594300,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'POLBAN',
      cityGroup: 'Bandung',
      aliases: ['polban', 'politeknik negeri bandung'],
      target: DestinationTarget(
        id: 'polban_bandung',
        name: 'Politeknik Negeri Bandung (POLBAN)',
        address: 'Jl. Gegerkalong Hilir, Ciwaruga, Parongpong',
        city: 'Bandung',
        latitude: -6.872200,
        longitude: 107.573800,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNPAR',
      cityGroup: 'Bandung',
      aliases: ['unpar', 'parahyangan', 'ciumbuleuit'],
      target: DestinationTarget(
        id: 'unpar_bandung',
        name: 'Universitas Katolik Parahyangan (UNPAR)',
        address: 'Jl. Ciumbuleuit No. 94, Cidadap',
        city: 'Bandung',
        latitude: -6.874600,
        longitude: 107.604800,
      ),
    ),

    // Banjarmasin
    IndonesianCampusEntry(
      shortLabel: 'ULM Banjarmasin',
      cityGroup: 'Banjarmasin',
      aliases: ['ulm', 'unlam', 'lambung mangkurat'],
      target: DestinationTarget(
        id: 'ulm_banjarmasin',
        name: 'Universitas Lambung Mangkurat (ULM)',
        address: 'Jl. Brigjen H. Hasan Basri, Kayu Tangi',
        city: 'Banjarmasin',
        latitude: -3.298600,
        longitude: 114.585500,
      ),
    ),

    // Bogor
    IndonesianCampusEntry(
      shortLabel: 'IPB Dramaga',
      cityGroup: 'Bogor',
      isPopular: true,
      aliases: ['ipb', 'dramaga', 'institut pertanian bogor'],
      target: DestinationTarget(
        id: 'ipb_dramaga',
        name: 'IPB University (Kampus Dramaga)',
        address: 'Jl. Raya Dramaga, Babakan, Dramaga',
        city: 'Bogor',
        latitude: -6.554000,
        longitude: 106.725900,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNPAK Bogor',
      cityGroup: 'Bogor',
      aliases: ['unpak', 'pakuan'],
      target: DestinationTarget(
        id: 'unpak_bogor',
        name: 'Universitas Pakuan (UNPAK)',
        address: 'Jl. Pakuan, Tegallega, Bogor Tengah',
        city: 'Bogor',
        latitude: -6.599300,
        longitude: 106.812400,
      ),
    ),

    // Depok
    IndonesianCampusEntry(
      shortLabel: 'UI',
      cityGroup: 'Depok',
      isPopular: true,
      aliases: ['ui', 'universitas indonesia', 'depok', 'margonda', 'kutek'],
      target: DestinationTarget(
        id: 'ui_depok',
        name: 'Universitas Indonesia (UI Depok)',
        address: 'Jl. Margonda Raya, Pondok Cina, Beji',
        city: 'Depok',
        latitude: -6.363300,
        longitude: 106.828700,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'Gunadarma Depok',
      cityGroup: 'Depok',
      aliases: ['gundar', 'gunadarma', 'kelapa dua'],
      target: DestinationTarget(
        id: 'gunadarma_depok',
        name: 'Universitas Gunadarma (Kampus D)',
        address: 'Jl. Margonda Raya No. 100, Pondok Cina',
        city: 'Depok',
        latitude: -6.368600,
        longitude: 106.833400,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'PNJ Depok',
      cityGroup: 'Depok',
      aliases: ['pnj', 'politeknik negeri jakarta'],
      target: DestinationTarget(
        id: 'pnj_depok',
        name: 'Politeknik Negeri Jakarta (PNJ)',
        address: 'Jl. Prof. DR. G.A. Siwabessy, Kukusan, Beji',
        city: 'Depok',
        latitude: -6.370900,
        longitude: 106.823500,
      ),
    ),

    // Jakarta
    IndonesianCampusEntry(
      shortLabel: 'PKN STAN',
      cityGroup: 'Jakarta',
      isPopular: true,
      aliases: ['stan', 'pkn stan', 'bintaro'],
      target: DestinationTarget(
        id: 'pkn_stan',
        name: 'Politeknik Keuangan Negara (PKN STAN)',
        address: 'Jl. Bintaro Utama Sektor V, Pondok Aren',
        city: 'Tangerang Selatan / Jakarta',
        latitude: -6.265400,
        longitude: 106.734700,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'BINUS Kemanggisan',
      cityGroup: 'Jakarta',
      aliases: ['binus', 'bina nusantara', 'anggrek', 'syahdan'],
      target: DestinationTarget(
        id: 'binus_anggrek',
        name: 'BINUS University (Kampus Anggrek)',
        address: 'Jl. Kebon Jeruk Raya No. 27, Kemanggisan',
        city: 'Jakarta Barat',
        latitude: -6.201800,
        longitude: 106.781500,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'Trisakti',
      cityGroup: 'Jakarta',
      aliases: ['trisakti', 'usakti', 'grogol'],
      target: DestinationTarget(
        id: 'trisakti_jkt',
        name: 'Universitas Trisakti (Kampus A)',
        address: 'Jl. Kyai Tapa No. 1, Grogol Petamburan',
        city: 'Jakarta Barat',
        latitude: -6.167400,
        longitude: 106.790300,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNJ',
      cityGroup: 'Jakarta',
      aliases: ['unj', 'rawamangun', 'negeri jakarta'],
      target: DestinationTarget(
        id: 'unj_rawamangun',
        name: 'Universitas Negeri Jakarta (UNJ)',
        address: 'Jl. Rawamangun Muka, Pulo Gadung',
        city: 'Jakarta Timur',
        latitude: -6.194500,
        longitude: 106.879400,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UIN Jakarta',
      cityGroup: 'Jakarta',
      aliases: ['uin jakarta', 'uin ciputat', 'syarif hidayatullah'],
      target: DestinationTarget(
        id: 'uin_jakarta',
        name: 'UIN Syarif Hidayatullah Jakarta',
        address: 'Jl. Ir. H. Juanda No. 95, Ciputat Timur',
        city: 'Tangerang Selatan / Jakarta',
        latitude: -6.306500,
        longitude: 106.756300,
      ),
    ),

    // Jember
    IndonesianCampusEntry(
      shortLabel: 'UNEJ',
      cityGroup: 'Jember',
      aliases: ['unej', 'universitas jember'],
      target: DestinationTarget(
        id: 'unej_jember',
        name: 'Universitas Jember (UNEJ)',
        address: 'Jl. Kalimantan No. 37, Sumbersari',
        city: 'Jember',
        latitude: -8.165200,
        longitude: 113.716900,
      ),
    ),

    // Lampung
    IndonesianCampusEntry(
      shortLabel: 'UNILA',
      cityGroup: 'Lampung',
      aliases: ['unila', 'universitas lampung'],
      target: DestinationTarget(
        id: 'unila_lampung',
        name: 'Universitas Lampung (UNILA)',
        address: 'Jl. Prof. Dr. Sumantri Brojonegoro No. 1, Rajabasa',
        city: 'Bandar Lampung',
        latitude: -5.364600,
        longitude: 105.243500,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'ITERA',
      cityGroup: 'Lampung',
      aliases: ['itera', 'institut teknologi sumatera'],
      target: DestinationTarget(
        id: 'itera_lampung',
        name: 'Institut Teknologi Sumatera (ITERA)',
        address: 'Jl. Terusan Ryacudu, Way Huwi, Jati Agung',
        city: 'Lampung Selatan',
        latitude: -5.358300,
        longitude: 105.314800,
      ),
    ),

    // Makassar
    IndonesianCampusEntry(
      shortLabel: 'UNHAS',
      cityGroup: 'Makassar',
      isPopular: true,
      aliases: ['unhas', 'hasanuddin', 'tamalanrea'],
      target: DestinationTarget(
        id: 'unhas_makassar',
        name: 'Universitas Hasanuddin (UNHAS)',
        address: 'Jl. Perintis Kemerdekaan KM. 10, Tamalanrea',
        city: 'Makassar',
        latitude: -5.135400,
        longitude: 119.489700,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNM Makassar',
      cityGroup: 'Makassar',
      aliases: ['unm', 'universitas negeri makassar', 'pettaran'],
      target: DestinationTarget(
        id: 'unm_makassar',
        name: 'Universitas Negeri Makassar (UNM)',
        address: 'Jl. A. P. Pettarani, Tidung, Rappocini',
        city: 'Makassar',
        latitude: -5.168300,
        longitude: 119.435700,
      ),
    ),

    // Malang
    IndonesianCampusEntry(
      shortLabel: 'UB',
      cityGroup: 'Malang',
      isPopular: true,
      aliases: ['ub', 'brawijaya', 'malang'],
      target: DestinationTarget(
        id: 'ub_malang',
        name: 'Universitas Brawijaya (UB Malang)',
        address: 'Jl. Veteran, Ketawanggede, Lowokwaru',
        city: 'Malang',
        latitude: -7.952500,
        longitude: 112.614400,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UM Malang',
      cityGroup: 'Malang',
      aliases: ['um', 'universitas negeri malang'],
      target: DestinationTarget(
        id: 'um_malang',
        name: 'Universitas Negeri Malang (UM)',
        address: 'Jl. Semarang No. 5, Sumbersari, Lowokwaru',
        city: 'Malang',
        latitude: -7.961400,
        longitude: 112.617400,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UMM Malang',
      cityGroup: 'Malang',
      aliases: ['umm', 'muhammadiyah malang', 'tlogomas'],
      target: DestinationTarget(
        id: 'umm_malang',
        name: 'Universitas Muhammadiyah Malang (UMM)',
        address: 'Jl. Raya Tlogomas No. 246, Lowokwaru',
        city: 'Malang',
        latitude: -7.921200,
        longitude: 112.596900,
      ),
    ),

    // Medan
    IndonesianCampusEntry(
      shortLabel: 'USU',
      cityGroup: 'Medan',
      isPopular: true,
      aliases: ['usu', 'sumatera utara', 'padang bulan'],
      target: DestinationTarget(
        id: 'usu_medan',
        name: 'Universitas Sumatera Utara (USU)',
        address: 'Jl. Dr. Mansyur No. 9, Medan Baru',
        city: 'Medan',
        latitude: 3.565100,
        longitude: 98.657500,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNIMED',
      cityGroup: 'Medan',
      aliases: ['unimed', 'universitas negeri medan'],
      target: DestinationTarget(
        id: 'unimed_medan',
        name: 'Universitas Negeri Medan (UNIMED)',
        address: 'Jl. Willem Iskandar / Pasar V, Medan Estate',
        city: 'Medan',
        latitude: 3.608700,
        longitude: 98.717600,
      ),
    ),

    // Padang
    IndonesianCampusEntry(
      shortLabel: 'UPI YPTK Padang',
      cityGroup: 'Padang',
      isPopular: true,
      aliases: ['upi', 'upi yptk', 'yptk', 'lubuk begalung', 'lubeg'],
      target: DummyData.defaultDestination,
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNAND',
      cityGroup: 'Padang',
      isPopular: true,
      aliases: ['unand', 'andalas', 'limau manis'],
      target: DestinationTarget(
        id: 'unand',
        name: 'Universitas Andalas (UNAND)',
        address: 'Limau Manis, Kec. Pauh',
        city: 'Kota Padang',
        latitude: -0.914562,
        longitude: 100.460831,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNP',
      cityGroup: 'Padang',
      isPopular: true,
      aliases: ['unp', 'negeri padang', 'air tawar'],
      target: DestinationTarget(
        id: 'unp',
        name: 'Universitas Negeri Padang (UNP)',
        address: 'Jl. Prof. Dr. Hamka, Air Tawar Barat',
        city: 'Kota Padang',
        latitude: -0.897360,
        longitude: 100.349860,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'PNP Padang',
      cityGroup: 'Padang',
      aliases: ['pnp', 'politeknik negeri padang'],
      target: DestinationTarget(
        id: 'pnp',
        name: 'Politeknik Negeri Padang (PNP)',
        address: 'Kampus Limau Manis, Kec. Pauh',
        city: 'Kota Padang',
        latitude: -0.913200,
        longitude: 100.458900,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UIN Imam Bonjol',
      cityGroup: 'Padang',
      aliases: ['uin padang', 'uin ib', 'imam bonjol', 'sungai bangek'],
      target: DestinationTarget(
        id: 'uin_ib_padang',
        name: 'UIN Imam Bonjol Padang (Kampus III)',
        address: 'Jl. Prof. Mahmud Yunus / Sungai Bangek, Koto Tangah',
        city: 'Kota Padang',
        latitude: -0.844200,
        longitude: 100.371200,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'Univ Bung Hatta',
      cityGroup: 'Padang',
      aliases: ['ubh', 'bung hatta', 'ulak karang'],
      target: DestinationTarget(
        id: 'ubh_padang',
        name: 'Universitas Bung Hatta (Kampus I Ulak Karang)',
        address: 'Jl. Sumatera, Ulak Karang Selatan, Padang Utara',
        city: 'Kota Padang',
        latitude: -0.909400,
        longitude: 100.350200,
      ),
    ),

    // Palembang
    IndonesianCampusEntry(
      shortLabel: 'UNSRI Indralaya',
      cityGroup: 'Palembang',
      aliases: ['unsri', 'sriwijaya', 'indralaya'],
      target: DestinationTarget(
        id: 'unsri_indralaya',
        name: 'Universitas Sriwijaya (UNSRI Indralaya)',
        address: 'Jl. Palembang - Prabumulih KM. 32, Indralaya',
        city: 'Ogan Ilir / Palembang',
        latitude: -3.219400,
        longitude: 104.649700,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNSRI Bukit',
      cityGroup: 'Palembang',
      aliases: ['unsri bukit', 'bukit besar'],
      target: DestinationTarget(
        id: 'unsri_bukit',
        name: 'Universitas Sriwijaya (UNSRI Bukit Besar)',
        address: 'Jl. Srijaya Negara, Bukit Lama, Ilir Barat I',
        city: 'Palembang',
        latitude: -2.984500,
        longitude: 104.732700,
      ),
    ),

    // Pekanbaru
    IndonesianCampusEntry(
      shortLabel: 'UNRI Pekanbaru',
      cityGroup: 'Pekanbaru',
      aliases: ['unri', 'riau', 'panam'],
      target: DestinationTarget(
        id: 'unri_pekanbaru',
        name: 'Universitas Riau (UNRI Panam)',
        address: 'Jl. H.R. Soebrantas KM. 12,5, Simpang Baru',
        city: 'Pekanbaru',
        latitude: 0.478400,
        longitude: 101.380200,
      ),
    ),

    // Purwokerto
    IndonesianCampusEntry(
      shortLabel: 'UNSOED',
      cityGroup: 'Purwokerto',
      aliases: ['unsoed', 'jenderal soedirman', 'purwokerto'],
      target: DestinationTarget(
        id: 'unsoed_purwokerto',
        name: 'Universitas Jenderal Soedirman (UNSOED)',
        address: 'Jl. Prof. Dr. HR Boenyamin No. 708, Grendeng',
        city: 'Purwokerto',
        latitude: -7.409400,
        longitude: 109.248500,
      ),
    ),

    // Samarinda
    IndonesianCampusEntry(
      shortLabel: 'UNMUL',
      cityGroup: 'Samarinda',
      aliases: ['unmul', 'mulawarman'],
      target: DestinationTarget(
        id: 'unmul_samarinda',
        name: 'Universitas Mulawarman (UNMUL)',
        address: 'Jl. Kuaro, Gn. Kelua, Samarinda Ulu',
        city: 'Samarinda',
        latitude: -0.470100,
        longitude: 117.155800,
      ),
    ),

    // Semarang
    IndonesianCampusEntry(
      shortLabel: 'UNDIP',
      cityGroup: 'Semarang',
      isPopular: true,
      aliases: ['undip', 'diponegoro', 'tembalang'],
      target: DestinationTarget(
        id: 'undip_semarang',
        name: 'Universitas Diponegoro (UNDIP Tembalang)',
        address: 'Jl. Prof. Sudarto, Tembalang',
        city: 'Semarang',
        latitude: -7.050500,
        longitude: 110.435700,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNNES',
      cityGroup: 'Semarang',
      aliases: ['unnes', 'universitas negeri semarang', 'sekaran'],
      target: DestinationTarget(
        id: 'unnes_semarang',
        name: 'Universitas Negeri Semarang (UNNES)',
        address: 'Sekaran, Gunungpati',
        city: 'Semarang',
        latitude: -7.051000,
        longitude: 110.392400,
      ),
    ),

    // Solo
    IndonesianCampusEntry(
      shortLabel: 'UNS Solo',
      cityGroup: 'Solo',
      aliases: ['uns', 'sebelas maret', 'kentingan', 'surakarta'],
      target: DestinationTarget(
        id: 'uns_solo',
        name: 'Universitas Sebelas Maret (UNS Solo)',
        address: 'Jl. Ir. Sutami No. 36A, Jebres',
        city: 'Surakarta / Solo',
        latitude: -7.558700,
        longitude: 110.855900,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UMS Solo',
      cityGroup: 'Solo',
      aliases: ['ums', 'muhammadiyah surakarta', 'pabelan'],
      target: DestinationTarget(
        id: 'ums_solo',
        name: 'Universitas Muhammadiyah Surakarta (UMS)',
        address: 'Jl. A. Yani, Mendungan, Pabelan, Kartasura',
        city: 'Sukoharjo / Solo',
        latitude: -7.556200,
        longitude: 110.770200,
      ),
    ),

    // Surabaya
    IndonesianCampusEntry(
      shortLabel: 'UNAIR',
      cityGroup: 'Surabaya',
      isPopular: true,
      aliases: ['unair', 'airlangga', 'mulyorejo'],
      target: DestinationTarget(
        id: 'unair_surabaya',
        name: 'Universitas Airlangga (UNAIR Kampus C)',
        address: 'Mulyorejo, Kec. Mulyorejo',
        city: 'Surabaya',
        latitude: -7.268800,
        longitude: 112.784600,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'ITS',
      cityGroup: 'Surabaya',
      isPopular: true,
      aliases: ['its', 'sepuluh nopember', 'sukolilo', 'keputih'],
      target: DestinationTarget(
        id: 'its_surabaya',
        name: 'Institut Teknologi Sepuluh Nopember (ITS)',
        address: 'Jl. Raya ITS, Keputih, Sukolilo',
        city: 'Surabaya',
        latitude: -7.282400,
        longitude: 112.794400,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNESA Ketintang',
      cityGroup: 'Surabaya',
      aliases: ['unesa', 'universitas negeri surabaya', 'ketintang'],
      target: DestinationTarget(
        id: 'unesa_ketintang',
        name: 'Universitas Negeri Surabaya (UNESA Ketintang)',
        address: 'Jl. Ketintang, Gayungan',
        city: 'Surabaya',
        latitude: -7.314300,
        longitude: 112.728900,
      ),
    ),

    // Yogyakarta
    IndonesianCampusEntry(
      shortLabel: 'UGM',
      cityGroup: 'Yogyakarta',
      isPopular: true,
      aliases: ['ugm', 'gadjah mada', 'bulaksumur', 'jogja'],
      target: DestinationTarget(
        id: 'ugm_jogja',
        name: 'Universitas Gadjah Mada (UGM)',
        address: 'Bulaksumur, Caturtunggal, Sleman',
        city: 'Yogyakarta',
        latitude: -7.771300,
        longitude: 110.377600,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UNY',
      cityGroup: 'Yogyakarta',
      isPopular: true,
      aliases: ['uny', 'negeri yogyakarta', 'karangmalang'],
      target: DestinationTarget(
        id: 'uny_jogja',
        name: 'Universitas Negeri Yogyakarta (UNY)',
        address: 'Jl. Colombo No. 1, Karang Malang, Caturtunggal',
        city: 'Yogyakarta',
        latitude: -7.774800,
        longitude: 110.386900,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UMY',
      cityGroup: 'Yogyakarta',
      isPopular: true,
      aliases: ['umy', 'muhammadiyah yogyakarta', 'kasihan'],
      target: DestinationTarget(
        id: 'umy_jogja',
        name: 'Universitas Muhammadiyah Yogyakarta (UMY)',
        address: 'Jl. Brawijaya, Tamantirto, Kasihan, Bantul',
        city: 'Yogyakarta',
        latitude: -7.811300,
        longitude: 110.321800,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UII Yogyakarta',
      cityGroup: 'Yogyakarta',
      aliases: ['uii', 'universitas islam indonesia', 'kaliurang'],
      target: DestinationTarget(
        id: 'uii_jogja',
        name: 'Universitas Islam Indonesia (UII Terpadu)',
        address: 'Jl. Kaliurang KM. 14,5, Ngemplak, Sleman',
        city: 'Yogyakarta',
        latitude: -7.687300,
        longitude: 110.414300,
      ),
    ),
    IndonesianCampusEntry(
      shortLabel: 'UPN Veteran Jogja',
      cityGroup: 'Yogyakarta',
      aliases: ['upn jogja', 'upn veteran yogyakarta', 'condongcatur'],
      target: DestinationTarget(
        id: 'upn_jogja',
        name: 'UPN "Veteran" Yogyakarta',
        address: 'Jl. Padjajaran, Condongcatur, Depok, Sleman',
        city: 'Yogyakarta',
        latitude: -7.762300,
        longitude: 110.409000,
      ),
    ),
  ];

  static List<IndonesianCampusEntry> get popularCampuses =>
      allCampuses.where((c) => c.isPopular).toList();

  static Map<String, List<IndonesianCampusEntry>> get campusesByCity {
    final grouped = <String, List<IndonesianCampusEntry>>{};
    for (final entry in allCampuses) {
      grouped.putIfAbsent(entry.cityGroup, () => []).add(entry);
    }
    final sortedKeys = grouped.keys.toList()..sort();
    return {for (final key in sortedKeys) key: grouped[key]!};
  }

  static List<DestinationTarget> searchLocal(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return allCampuses
        .where((entry) => entry.matchesQuery(q))
        .map((entry) => entry.target)
        .toList();
  }
}
