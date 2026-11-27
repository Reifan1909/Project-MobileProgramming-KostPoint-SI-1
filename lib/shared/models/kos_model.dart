class KosReview {
  final String id;
  final String userId;
  final String reviewerName;
  final double rating;
  final String comment;
  final DateTime createdAt;
  final String? ownerReply;
  final DateTime? ownerReplyAt;

  const KosReview({
    required this.id,
    required this.userId,
    required this.reviewerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.ownerReply,
    this.ownerReplyAt,
  });

  KosReview copyWith({
    String? id,
    String? userId,
    String? reviewerName,
    double? rating,
    String? comment,
    DateTime? createdAt,
    String? ownerReply,
    DateTime? ownerReplyAt,
    bool clearOwnerReply = false,
  }) {
    return KosReview(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      reviewerName: reviewerName ?? this.reviewerName,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
      ownerReply: clearOwnerReply ? null : (ownerReply ?? this.ownerReply),
      ownerReplyAt: clearOwnerReply ? null : (ownerReplyAt ?? this.ownerReplyAt),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'reviewerName': reviewerName,
      'rating': rating,
      'comment': comment,
      'createdAt': createdAt.toIso8601String(),
      'ownerReply': ownerReply,
      'ownerReplyAt': ownerReplyAt?.toIso8601String(),
    };
  }

  factory KosReview.fromJson(Map<String, dynamic> json) {
    return KosReview(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      reviewerName: json['reviewerName'] as String? ?? 'Penyewa',
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      comment: json['comment'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      ownerReply: json['ownerReply'] as String?,
      ownerReplyAt: json['ownerReplyAt'] != null
          ? DateTime.tryParse(json['ownerReplyAt'] as String)
          : null,
    );
  }
}

class KosModel {
  final String id;
  final String ownerId;
  final String name;
  final String address;
  final String district;
  final double price;
  final String pricePeriod;
  final String type; // 'Putra', 'Putri', 'Campur'
  final double latitude;
  final double longitude;
  final String imageUrl;
  final List<String> images;
  final List<String> videos;
  final int remainingRooms;
  final int totalRooms;
  final List<String> facilities;
  final double rating;
  final int reviewCount;
  final List<KosReview> reviews;
  final bool isPremium;
  final String ownerPhone;
  final String description;

  const KosModel({
    required this.id,
    this.ownerId = '',
    required this.name,
    required this.address,
    required this.district,
    required this.price,
    this.pricePeriod = '/ bulan',
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.imageUrl,
    this.images = const [],
    this.videos = const [],
    required this.remainingRooms,
    required this.totalRooms,
    required this.facilities,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.reviews = const [],
    this.isPremium = false,
    required this.ownerPhone,
    required this.description,
  });

  bool get isAvailable => remainingRooms > 0;
  bool get hasRating => reviewCount > 0 && rating > 0;

  List<String> get allImages =>
      images.isNotEmpty ? images : (imageUrl.isNotEmpty ? [imageUrl] : const []);

  String get formattedPrice {
    final formattedNum = price.toInt().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return 'Rp $formattedNum$pricePeriod';
  }

  KosModel copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? address,
    String? district,
    double? price,
    String? pricePeriod,
    String? type,
    double? latitude,
    double? longitude,
    String? imageUrl,
    List<String>? images,
    List<String>? videos,
    int? remainingRooms,
    int? totalRooms,
    List<String>? facilities,
    double? rating,
    int? reviewCount,
    List<KosReview>? reviews,
    bool? isPremium,
    String? ownerPhone,
    String? description,
  }) {
    final effectiveImages = images ?? this.images;
    final effectiveImageUrl = imageUrl ??
        (effectiveImages.isNotEmpty ? effectiveImages.first : this.imageUrl);

    return KosModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      address: address ?? this.address,
      district: district ?? this.district,
      price: price ?? this.price,
      pricePeriod: pricePeriod ?? this.pricePeriod,
      type: type ?? this.type,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      imageUrl: effectiveImageUrl,
      images: effectiveImages,
      videos: videos ?? this.videos,
      remainingRooms: remainingRooms ?? this.remainingRooms,
      totalRooms: totalRooms ?? this.totalRooms,
      facilities: facilities ?? this.facilities,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      reviews: reviews ?? this.reviews,
      isPremium: isPremium ?? this.isPremium,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ownerId': ownerId,
      'name': name,
      'address': address,
      'district': district,
      'price': price,
      'pricePeriod': pricePeriod,
      'type': type,
      'latitude': latitude,
      'longitude': longitude,
      'imageUrl': imageUrl,
      'images': allImages,
      'videos': videos,
      'remainingRooms': remainingRooms,
      'totalRooms': totalRooms,
      'facilities': facilities,
      'rating': rating,
      'reviewCount': reviewCount,
      'reviews': reviews.map((r) => r.toJson()).toList(),
      'isPremium': isPremium,
      'ownerPhone': ownerPhone,
      'description': description,
    };
  }

  factory KosModel.fromJson(Map<String, dynamic> json) {
    final parsedImages = (json['images'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    final fallbackUrl = json['imageUrl'] as String? ?? '';
    final effectiveImages = parsedImages.isNotEmpty
        ? parsedImages
        : (fallbackUrl.isNotEmpty ? [fallbackUrl] : const <String>[]);

    final parsedVideos = (json['videos'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        const <String>[];

    final parsedReviews = (json['reviews'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(KosReview.fromJson)
            .toList() ??
        const <KosReview>[];

    final parsedReviewCount = parsedReviews.isNotEmpty
        ? parsedReviews.length
        : (json['reviewCount'] as int? ?? 0);
    final parsedRating = parsedReviews.isNotEmpty
        ? double.parse(
            (parsedReviews.fold<double>(0, (s, r) => s + r.rating) /
                    parsedReviews.length)
                .toStringAsFixed(1),
          )
        : (parsedReviewCount > 0
            ? ((json['rating'] as num?)?.toDouble() ?? 0.0)
            : 0.0);

    return KosModel(
      id: json['id'] as String? ?? '',
      ownerId: json['ownerId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      address: json['address'] as String? ?? '',
      district: json['district'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      pricePeriod: json['pricePeriod'] as String? ?? '/ bulan',
      type: json['type'] as String? ?? 'Campur',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      imageUrl: fallbackUrl.isNotEmpty
          ? fallbackUrl
          : (effectiveImages.isNotEmpty ? effectiveImages.first : ''),
      images: effectiveImages,
      videos: parsedVideos,
      remainingRooms: json['remainingRooms'] as int? ?? 0,
      totalRooms: json['totalRooms'] as int? ?? 0,
      facilities: (json['facilities'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      rating: parsedRating,
      reviewCount: parsedReviewCount,
      reviews: parsedReviews,
      isPremium: json['isPremium'] as bool? ?? false,
      ownerPhone: json['ownerPhone'] as String? ?? '',
      description: json['description'] as String? ?? '',
    );
  }
}

