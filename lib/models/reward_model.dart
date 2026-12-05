class RewardItem {
  final String id;
  final String title;
  final String subtitle;
  final int pointsCost;

  const RewardItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.pointsCost,
  });

  static const List<RewardItem> sampleRewards = [
    RewardItem(
      id: 'reward_discount_10',
      title: '10% Off at Green Café',
      subtitle: 'Show voucher code at checkout',
      pointsCost: 10,
    ),
    RewardItem(
      id: 'reward_upgrade_20',
      title: 'Free Drink Size Upgrade',
      subtitle: 'Valid with any reusable cup order',
      pointsCost: 20,
    ),
    RewardItem(
      id: 'reward_tote_50',
      title: 'Eco Cotton Tote Bag',
      subtitle: 'Pick up at participating eco partners',
      pointsCost: 50,
    ),
    RewardItem(
      id: 'reward_tree_100',
      title: 'Plant a Tree Contribution',
      subtitle: 'Fund one local tree planting initiative',
      pointsCost: 100,
    ),
  ];
}

class VoucherItem {
  final String id;
  final String title;
  final String code;
  final int pointsCost;
  final DateTime redeemedAt;
  final bool isUsed;

  const VoucherItem({
    required this.id,
    required this.title,
    required this.code,
    required this.pointsCost,
    required this.redeemedAt,
    this.isUsed = false,
  });

  VoucherItem copyWith({bool? isUsed}) {
    return VoucherItem(
      id: id,
      title: title,
      code: code,
      pointsCost: pointsCost,
      redeemedAt: redeemedAt,
      isUsed: isUsed ?? this.isUsed,
    );
  }
}
