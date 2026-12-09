import 'dart:convert';

List<ItemListing> itemListingFromJson(String str) =>
    List<ItemListing>.from(json.decode(str).map((x) => ItemListing.fromJson(x)));

String itemListingToJson(List<ItemListing> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class ItemListing {
  final String id;
  final int? userId;
  final String? sellerUsername;
  final String title;
  final String description;
  final String category;
  final String condition;
  final bool isFree;
  final String price;
  final String? imageUrl;
  final String? image;
  final String? displayImage;
  final String pickupLocation;
  final String? payoutMethod;
  final String? payoutAccountName;
  final String? payoutAccountNumber;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ItemOffer> offers;
  final List<ItemOrder> orders;

  ItemListing({
    required this.id,
    this.userId,
    this.sellerUsername,
    required this.title,
    required this.description,
    required this.category,
    required this.condition,
    required this.isFree,
    required this.price,
    this.imageUrl,
    this.image,
    this.displayImage,
    required this.pickupLocation,
    this.payoutMethod,
    this.payoutAccountName,
    this.payoutAccountNumber,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.offers = const [],
    this.orders = const [],
  });

  factory ItemListing.fromJson(Map<String, dynamic> json) => ItemListing(
        id: json["id"] ?? "",
        userId: json["user_id"],
        sellerUsername: json["seller_username"],
        title: json["title"] ?? "",
        description: json["description"] ?? "",
        category: json["category"] ?? "",
        condition: json["condition"] ?? "",
        isFree: json["is_free"] ?? false,
        price: json["price"]?.toString() ?? "0",
        imageUrl: json["image_url"],
        image: json["image"],
        displayImage: json["display_image"],
        pickupLocation: json["pickup_location"] ?? "",
        payoutMethod: json["payout_method"]?.toString(),
        payoutAccountName: json["payout_account_name"]?.toString(),
        payoutAccountNumber: json["payout_account_number"]?.toString(),
        status: json["status"] ?? "",
        createdAt: DateTime.tryParse(json["created_at"] ?? "") ?? DateTime.now(),
        updatedAt: DateTime.tryParse(json["updated_at"] ?? "") ?? DateTime.now(),
        offers: (json['offers'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((offer) => ItemOffer.fromJson(Map<String, dynamic>.from(offer)))
            .toList(),
        orders: (json['orders'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((order) => ItemOrder.fromJson(Map<String, dynamic>.from(order)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "user_id": userId,
        "title": title,
        "description": description,
        "category": category,
        "condition": condition,
        "is_free": isFree,
        "price": price,
        "image_url": imageUrl,
        "image": image,
        "display_image": displayImage,
        "pickup_location": pickupLocation,
        "status": status,
        "created_at": createdAt.toIso8601String(),
        "updated_at": updatedAt.toIso8601String(),
      };
}

class ItemOffer {
      final String id;
      final int? buyerId;
      final String buyerUsername;
      final String offeredPrice;
      final String note;
      final String status;

      const ItemOffer({
        required this.id,
        this.buyerId,
        required this.buyerUsername,
        required this.offeredPrice,
        required this.note,
        required this.status,
      });

      factory ItemOffer.fromJson(Map<String, dynamic> json) => ItemOffer(
            id: json['id']?.toString() ?? '',
            buyerId: int.tryParse(json['buyer_id']?.toString() ?? ''),
            buyerUsername: json['buyer_username']?.toString() ?? '',
            offeredPrice: json['offered_price']?.toString() ?? '0',
            note: json['note']?.toString() ?? '',
            status: json['status']?.toString() ?? 'PENDING',
          );
}

class ItemOrder {
      final String id;
      final int? buyerId;
      final int? sellerId;
      final String buyerUsername;
      final String sellerUsername;
      final String agreedPrice;
      final String stage;
      final String stageDisplay;
      final String paymentProofNote;
      final String codMeetingTime;
      final bool buyerConfirmed;
      final bool sellerConfirmed;

      const ItemOrder({
        required this.id,
        this.buyerId,
        this.sellerId,
        required this.buyerUsername,
        required this.sellerUsername,
        required this.agreedPrice,
        required this.stage,
        required this.stageDisplay,
        required this.paymentProofNote,
        required this.codMeetingTime,
        required this.buyerConfirmed,
        required this.sellerConfirmed,
      });

      factory ItemOrder.fromJson(Map<String, dynamic> json) => ItemOrder(
            id: json['id']?.toString() ?? '',
            buyerId: int.tryParse(json['buyer_id']?.toString() ?? ''),
            sellerId: int.tryParse(json['seller_id']?.toString() ?? ''),
            buyerUsername: json['buyer_username']?.toString() ?? '',
            sellerUsername: json['seller_username']?.toString() ?? '',
            agreedPrice: json['agreed_price']?.toString() ?? '0',
            stage: json['stage']?.toString() ?? '',
            stageDisplay: json['stage_display']?.toString() ?? '',
            paymentProofNote: json['payment_proof_note']?.toString() ?? '',
            codMeetingTime: json['cod_meeting_time']?.toString() ?? '',
            buyerConfirmed: json['buyer_confirmed'] == true,
            sellerConfirmed: json['seller_confirmed'] == true,
          );
}

class ItemOrderHistory {
  final ItemListing item;
  final ItemOrder order;
  final bool isBuyer;

  const ItemOrderHistory({
    required this.item,
    required this.order,
    required this.isBuyer,
  });

  factory ItemOrderHistory.fromJson(Map<String, dynamic> json) {
    final item = json['item'];
    if (item is! Map) {
      throw const FormatException('Data barang pada riwayat tidak valid.');
    }
    return ItemOrderHistory(
      item: ItemListing.fromJson(Map<String, dynamic>.from(item)),
      order: ItemOrder.fromJson(json),
      isBuyer: json['is_buyer'] == true,
    );
  }
}

class ItemChatHistory {
  final String id;
  final ItemListing item;
  final String peerId;
  final String peerUsername;
  final bool isSeller;
  final String lastMessage;

  const ItemChatHistory({
    required this.id,
    required this.item,
    required this.peerId,
    required this.peerUsername,
    required this.isSeller,
    required this.lastMessage,
  });

  factory ItemChatHistory.fromJson(Map<String, dynamic> json) {
    final item = json['item'];
    if (item is! Map) {
      throw const FormatException('Data barang pada chat tidak valid.');
    }
    return ItemChatHistory(
      id: json['id']?.toString() ?? '',
      item: ItemListing.fromJson(Map<String, dynamic>.from(item)),
      peerId: json['peer_id']?.toString() ?? '',
      peerUsername: json['peer_username']?.toString() ?? '',
      isSeller: json['is_seller'] == true,
      lastMessage: json['last_message']?.toString() ?? '',
    );
  }
}

class SalingBeliActivity {
  final List<ItemOrderHistory> orders;
  final List<ItemChatHistory> chats;

  const SalingBeliActivity({
    required this.orders,
    required this.chats,
  });

  factory SalingBeliActivity.fromJson(Map<String, dynamic> json) =>
      SalingBeliActivity(
          orders: (json['orders'] as List<dynamic>? ?? const [])
              .whereType<Map>()
              .map(
                (order) => ItemOrderHistory.fromJson(
                  Map<String, dynamic>.from(order),
                ),
              )
              .toList(),
          chats: (json['chats'] as List<dynamic>? ?? const [])
              .whereType<Map>()
              .map(
                (chat) => ItemChatHistory.fromJson(
                  Map<String, dynamic>.from(chat),
                ),
              )
              .toList(),
      );
}
