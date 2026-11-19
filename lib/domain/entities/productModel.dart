import 'package:ratnesh_gold_app/core/constants/karat_constants.dart';
import 'category_model.dart';

class ProductModel {
  final String id;
  final String? tagId;
  final String? tagNo;
  final String name;
  final String? nameSlug;
  final String? imageUrl;
  final List<String> images;
  final String? karat;
  bool isActive;

  final Map<String, dynamic>? rawData;

  final CategoryModel? category;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String? createdBy;
  final String? updatedBy;

  ProductModel({
    required this.id,
    this.tagId,
    this.tagNo,
    required this.name,
    this.nameSlug,
    this.imageUrl,
    this.images = const [],
    this.karat,
    required this.isActive,
    this.rawData,
    this.category,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
  });

  static List<String> _parseImages(dynamic value) {
    if (value is! List) return const [];
    final result = <String>[];
    for (final entry in value) {
      final image = entry?.toString().trim() ?? '';
      if (image.isEmpty) continue;
      if (result.contains(image)) continue;
      result.add(image);
    }
    return result;
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] ?? "",

      tagId: json['tagId']?.toString(),

      tagNo: json['tagNo'],

      name: json['name'] ?? "",

      nameSlug: json['nameSlug'],

      imageUrl: json['imageUrl'],

      images: _parseImages(json['images']),

      karat: json['karat'],

      isActive: json['isActive'] ?? false,

      rawData: json['rawData'] != null
          ? Map<String, dynamic>.from(json['rawData'])
          : null,

      category: json['category'] != null
          ? CategoryModel.fromJson(json['category'])
          : null,

      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'])
          : null,

      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'])
          : null,

      createdBy: json['createdBy'],

      updatedBy: json['updatedBy'],
    );
  }

  
  

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "tagId": tagId,
      "tagNo": tagNo,
      "name": name,
      "nameSlug": nameSlug,
      "imageUrl": imageUrl,
      "images": images,
      "karat": karat,
      "isActive": isActive,
      "rawData": rawData,
      "category": category,
      "createdAt": createdAt?.toIso8601String(),
      "updatedAt": updatedAt?.toIso8601String(),
      "createdBy": createdBy,
      "updatedBy": updatedBy,
    };
  }

  
  

  ProductModel copyWith({
    String? id,
    String? tagId,
    String? tagNo,
    String? name,
    String? nameSlug,
    String? imageUrl,
    List<String>? images,
    String? karat,
    bool? isActive,
    Map<String, dynamic>? rawData,
    CategoryModel? category,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? updatedBy,
  }) {
    return ProductModel(
      id: id ?? this.id,
      tagId: tagId ?? this.tagId,
      tagNo: tagNo ?? this.tagNo,
      name: name ?? this.name,
      nameSlug: nameSlug ?? this.nameSlug,
      imageUrl: imageUrl ?? this.imageUrl,
      images: images ?? this.images,
      karat: karat ?? this.karat,
      isActive: isActive ?? this.isActive,
      rawData: rawData ?? this.rawData,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  String? get touch {
    if (karat != null) {
      final result = _resolveKarat(karat!);
      if (result != null) return result;
    }

    if (tagNo != null && tagNo!.length >= 2) {
      final result = _resolvePurity(tagNo!.substring(0, 2));
      if (result != null) return result;
    }

    final raw =
        rawData?['SalesTouch']?.toString().trim() ??
        rawData?['Touch']?.toString().trim();
    if (raw != null && raw.isNotEmpty) {
      final result = _resolvePurity(raw);
      if (result != null) return result;
    }

    if (name.isNotEmpty) {
      final result = _resolvePurity(name);
      if (result != null) return result;
      final result2 = _resolveKarat(name);
      if (result2 != null) return result2;
    }

    return null;
  }

  static String? _resolvePurity(String raw) {
    final match = RegExp(r'^(\d+(?:\.\d+)?)').firstMatch(raw.trim());
    final numStr = match?.group(1);
    if (numStr == null) return null;
    var value = double.tryParse(numStr);
    if (value == null) return null;

    if (value < 1) {
      value *= 1000;
    } else if (value < 100) {
      value *= 10;
    }
    value = value.roundToDouble();

    final karatNum = KaratConstants.karatFromTouchValue(value.toInt());
    if (karatNum != null) return '$numStr ($karatNum K)';

    return null;
  }

  static String? _resolveKarat(String raw) {
    final match = RegExp(
      r'(\d+)\s*K',
      caseSensitive: false,
    ).firstMatch(raw.trim());
    final numStr = match?.group(1);
    if (numStr == null) return null;
    final value = int.tryParse(numStr);
    if (value == null) return null;

    final karatLabel = '${value}K';
    final purity = KaratConstants.formattedPurity(karatLabel);
    return purity.isNotEmpty ? purity : null;
  }

  int? get karatNumber {
    if (karat != null) {
      final match = RegExp(r'(\d+)').firstMatch(karat!);
      if (match != null) {
        final n = int.tryParse(match.group(1)!);
        if (n != null && [9, 14, 18, 20, 22, 24].contains(n)) return n;
      }
    }
    final t = touch;
    if (t != null) {
      final match = RegExp(r'\((\d+)\s*K\)').firstMatch(t);
      if (match != null) return int.tryParse(match.group(1)!);
    }
    if (tagNo != null && tagNo!.length >= 2) {
      final prefix = tagNo!.substring(0, 2);
      final n = int.tryParse(prefix);
      if (n != null) {
        final karat = KaratConstants.karatFromTouchValue(n);
        if (karat != null) return karat;
      }
    }
    if (name.isNotEmpty) {
      final match = RegExp(r'(\d+)\s*K', caseSensitive: false).firstMatch(name);
      if (match != null) {
        final n = int.tryParse(match.group(1)!);
        if (n != null && [9, 14, 18, 20, 22, 24].contains(n)) return n;
      }
      final purityMatch = RegExp(r'^(\d{2})').firstMatch(name.trim());
      if (purityMatch != null) {
        final n = int.tryParse(purityMatch.group(1)!);
        if (n != null) {
          final karat = KaratConstants.karatFromTouchValue(n);
          if (karat != null) return karat;
        }
      }
    }
    return null;
  }

  double? get salesTouch {
    final raw =
        rawData?['SalesTouch']?.toString().trim() ??
        rawData?['Touch']?.toString().trim();
    if (raw == null || raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  double? get grossWeight {
    final value = rawData?['GrossWt'];

    if (value == null) return null;

    return double.tryParse(value.toString());
  }

  double? get fineWeight {
    final value = rawData?['FineWt'];

    if (value == null) return null;

    return double.tryParse(value.toString());
  }

  double? get karigarNetWt {
    final value = rawData?['KarigarNetWt'];

    if (value == null) return null;

    return double.tryParse(value.toString());
  }

  double? get netWeight {
    final value = rawData?['NetWt'];

    if (value == null) return null;

    return double.tryParse(value.toString());
  }

  String? get itemName {
    return rawData?['ItemName'];
  }

  String? get designName {
    return rawData?['DesignName'];
  }

  String? get groupName {
    return rawData?['GroupName'];
  }

  String? get subItemName {
    return rawData?['SubItemName'];
  }

  String? get barcode {
    return rawData?['Barcode']?.toString();
  }

  String? get size {
    final value = rawData?['Size1'];
    if (value == null) return null;
    return value.toString();
  }

  String? get metalType {
    return rawData?['MetalType'];
  }

  String? get genderName {
    return rawData?['GenderName'];
  }

  String? get designCode {
    return rawData?['DesignCode'];
  }

  String? get stockImage {
    return rawData?['imageurl'];
  }

  String? get displayImageUrl => imageUrl ?? stockImage;

  List<String> get galleryImages {
    final cleaned = images.where((e) => e.trim().isNotEmpty).toList();
    if (cleaned.isNotEmpty) return cleaned;
    final demo = demoGalleryImages;
    if (demo.isNotEmpty) return demo;
    final fallback = displayImageUrl;
    return fallback != null && fallback.trim().isNotEmpty
        ? [fallback]
        : const [];
  }

  // TEMPORARY: hardcoded galleries so the multi-image UI can be seen against the
  // live API, which does not return `images` yet. Delete this and the two usages
  // once the backend with gallery support is deployed.
  static const Map<String, List<String>> _demoGalleries = {
    '84LR-477': [
      'https://pub-b3d833affd70422a9e7369888f85ab52.r2.dev/ArhamInventory/stockImages/2645229d-b2fb-44ce-bb54-af6b0749de29.jpg',
      'https://pub-b3d833affd70422a9e7369888f85ab52.r2.dev/ArhamInventory/stockImages/3c7ff771-3805-4ec5-a871-8996d0cea805.jpg',
      'https://pub-b3d833affd70422a9e7369888f85ab52.r2.dev/ArhamInventory/stockImages/570e4a51-0558-4640-a549-5336e13e7976.jpg',
    ],
  };

  List<String> get demoGalleryImages {
    final key = tagNo?.trim().toUpperCase();
    if (key == null || key.isEmpty) return const [];
    return _demoGalleries[key] ?? const [];
  }

  String? get voucherNo {
    return rawData?['VoucherNo'];
  }

  String? get hsnCode {
    return rawData?['HSNCode'];
  }

  double? get wastagePercent {
    final value = rawData?['WastagePrc'];

    if (value == null) return null;

    return double.tryParse(value.toString());
  }

  double? get salesWastagePercent {
    final value = rawData?['SalesWastagePrc'];

    if (value == null) return null;

    return double.tryParse(value.toString());
  }

  bool get isOld22kReadyStock =>
      name.startsWith('OLD ') && karatNumber == 22;

  int? get approvalStockTag {
    final value = rawData?['ApprovalStocktag'];
    if (value == null) return null;
    return int.tryParse(value.toString());
  }
}
