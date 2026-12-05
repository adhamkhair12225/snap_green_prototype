class ScanResultModel {
  final String scanId;
  final String imagePath;
  final String productName;
  final String materialType;
  final String recyclingCode;
  final String recyclingInfo;
  final String description;
  final List<String> usageSteps;
  final List<String> cleaningSteps;
  final List<String> safetySteps;
  final List<String> recyclingSteps;
  final List<String> commonlyUsedIn;
  final bool isPrototypeSample;

  const ScanResultModel({
    required this.scanId,
    required this.imagePath,
    required this.productName,
    required this.materialType,
    required this.recyclingCode,
    required this.recyclingInfo,
    required this.description,
    required this.usageSteps,
    required this.cleaningSteps,
    required this.safetySteps,
    required this.recyclingSteps,
    required this.commonlyUsedIn,
    this.isPrototypeSample = true,
  });

  /// Default sample item shown in Usage Guide and Recycling Guide when opened directly.
  static ScanResultModel defaultPlasticBottle({
    String scanId = 'default_pet_sample',
    String imagePath = '',
  }) {
    return ScanResultModel(
      scanId: scanId,
      imagePath: imagePath,
      productName: 'Plastic Bottle',
      materialType: 'PET (Code 1)',
      recyclingCode: '1',
      recyclingInfo:
          'Widely accepted in curbside recycling bins and reverse vending machines.',
      description:
          'Lightweight clear polyethylene terephthalate container commonly used for water and soft drinks.',
      usageSteps: const [
        'Store in a cool, dry place away from direct sunlight.',
        'Intended for single beverage use; avoid refilling with hot liquids.',
        'Check the bottom triangle symbol for resin code 1 (PET).',
      ],
      cleaningSteps: const [
        'Empty all remaining liquid before recycling.',
        'Rinse lightly with cold water to remove residue.',
        'Clean before placing into the recycling bin.',
      ],
      safetySteps: const [
        'Keep away from heat sources and open flames.',
        'Do not microwave or pour boiling water into PET bottles.',
        'Remove loose caps or twist them back tightly per local rules.',
      ],
      recyclingSteps: const [
        'Empty and rinse the bottle thoroughly.',
        'Remove caps and labels if required locally.',
        'Flatten the bottle to save bin space.',
        'Put in the designated plastic recycling bin.',
      ],
      commonlyUsedIn: const [
        'Water & beverage bottles',
        'Food jars & salad trays',
        'Recycled polyester fibers',
      ],
      isPrototypeSample: true,
    );
  }
}
