import 'detection.dart';
import 'prediction_response.dart';

class ScanResultModel {
  final String scanId;
  final String imagePath;
  final PredictionResponse? prediction;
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

  const ScanResultModel({
    required this.scanId,
    required this.imagePath,
    this.prediction,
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
  });

  List<Detection> get detections => prediction?.detections ?? const [];
  int get detectionCount => prediction?.count ?? detections.length;
  bool get hasDetections => detections.isNotEmpty;
  double get primaryConfidence =>
      detections.isNotEmpty ? detections.first.confidence : 0.0;

  /// Builds a typed [ScanResultModel] from the real AI API [PredictionResponse].
  factory ScanResultModel.fromPrediction({
    required String scanId,
    required String imagePath,
    required PredictionResponse prediction,
  }) {
    if (prediction.isEmpty) {
      return ScanResultModel(
        scanId: scanId,
        imagePath: imagePath,
        prediction: prediction,
        productName: 'No Recyclable Material Detected',
        materialType: 'Unrecognized',
        recyclingCode: '-',
        recyclingInfo:
            'No supported recyclable objects were detected in this image.',
        description:
            'Try taking another photo with clearer lighting and the item centered.',
        usageSteps: const [
          'Ensure the item is clearly visible against a plain background.',
        ],
        cleaningSteps: const [
          'Clean items are easier to inspect and recycle.',
        ],
        safetySteps: const [
          'Follow your local municipal waste sorting guidelines.',
        ],
        recyclingSteps: const [
          'Check packaging for a recycling symbol or resin code.',
        ],
        commonlyUsedIn: const ['General household packaging'],
      );
    }

    final primary = prediction.detections.first;
    final materialMeta = _guideForMaterial(primary.label, primary.classId);

    return ScanResultModel(
      scanId: scanId,
      imagePath: imagePath,
      prediction: prediction,
      productName: primary.label,
      materialType: materialMeta.materialType,
      recyclingCode: materialMeta.recyclingCode,
      recyclingInfo: materialMeta.recyclingInfo,
      description: materialMeta.description,
      usageSteps: materialMeta.usageSteps,
      cleaningSteps: materialMeta.cleaningSteps,
      safetySteps: materialMeta.safetySteps,
      recyclingSteps: materialMeta.recyclingSteps,
      commonlyUsedIn: materialMeta.commonlyUsedIn,
    );
  }

  /// Default sample item shown when Usage Guide or Recycling Guide is opened
  /// directly from the Home screen without a scan.
  static ScanResultModel defaultPlasticBottle({
    String scanId = 'default_pet_sample',
    String imagePath = '',
  }) {
    const meta = _MaterialGuideMeta(
      materialType: 'Plastic (PET / HDPE)',
      recyclingCode: '1 / 2',
      recyclingInfo:
          'Widely accepted in curbside recycling bins and reverse vending machines.',
      description:
          'Lightweight plastic container commonly used for water, soft drinks, and household goods.',
      usageSteps: [
        'Store in a cool, dry place away from direct sunlight.',
        'Check the bottom triangle symbol for the plastic resin code.',
      ],
      cleaningSteps: [
        'Empty all remaining liquid before recycling.',
        'Rinse lightly with cold water to remove residue.',
      ],
      safetySteps: [
        'Keep away from heat sources and open flames.',
        'Do not microwave single-use plastic containers.',
      ],
      recyclingSteps: [
        'Empty and rinse the plastic container.',
        'Flatten to save bin space and put caps back if accepted.',
        'Place into the designated plastic recycling bin.',
      ],
      commonlyUsedIn: [
        'Water & beverage bottles',
        'Food jars & trays',
        'Household packaging',
      ],
    );

    return ScanResultModel(
      scanId: scanId,
      imagePath: imagePath,
      productName: 'Plastic',
      materialType: meta.materialType,
      recyclingCode: meta.recyclingCode,
      recyclingInfo: meta.recyclingInfo,
      description: meta.description,
      usageSteps: meta.usageSteps,
      cleaningSteps: meta.cleaningSteps,
      safetySteps: meta.safetySteps,
      recyclingSteps: meta.recyclingSteps,
      commonlyUsedIn: meta.commonlyUsedIn,
    );
  }

  static _MaterialGuideMeta _guideForMaterial(String label, int classId) {
    switch (label.toLowerCase()) {
      case 'cardboard':
        return const _MaterialGuideMeta(
          materialType: 'Cardboard (PAP 20)',
          recyclingCode: '20',
          recyclingInfo:
              'Corrugated cardboard is highly recyclable when kept dry and flattened.',
          description:
              'Sturdy multi-layer paperboard commonly used for shipping boxes and packaging.',
          usageSteps: [
            'Reuse intact boxes for storage or shipping when possible.',
            'Keep dry so paper fibers remain strong for recycling.',
          ],
          cleaningSteps: [
            'Remove packing tape, plastic film, and foam inserts.',
            'Keep grease-soaked food parts out of the recycling bin.',
          ],
          safetySteps: [
            'Flatten boxes carefully and watch for metal staples.',
            'Keep away from damp areas and open flames.',
          ],
          recyclingSteps: [
            'Empty the box and remove non-paper tape or padding.',
            'Flatten all cardboard panels flat to save space.',
            'Place in the paper and cardboard recycling bin.',
          ],
          commonlyUsedIn: [
            'Shipping & delivery boxes',
            'Product cartons',
            'Packaging dividers',
          ],
        );
      case 'plastic':
        return const _MaterialGuideMeta(
          materialType: 'Plastic (PET / HDPE)',
          recyclingCode: '1 / 2',
          recyclingInfo:
              'Most rigid plastic bottles and jugs are accepted in plastic recycling streams.',
          description:
              'Recyclable polymer container commonly used for beverages and household products.',
          usageSteps: [
            'Store away from high heat and direct sunlight.',
            'Check the resin identification code stamped on the base.',
          ],
          cleaningSteps: [
            'Drain any remaining liquids or food.',
            'Rinse lightly with water before placing in the bin.',
          ],
          safetySteps: [
            'Do not burn or heat single-use plastics.',
            'Avoid refilling single-use bottles with hot liquids.',
          ],
          recyclingSteps: [
            'Empty and rinse the plastic item.',
            'Crush or flatten bottles to save space.',
            'Drop into the plastic recycling bin.',
          ],
          commonlyUsedIn: [
            'Beverage bottles',
            'Food containers',
            'Detergent jugs',
          ],
        );
      case 'can':
        return const _MaterialGuideMeta(
          materialType: 'Metal Can (ALU 41)',
          recyclingCode: '41',
          recyclingInfo:
              'Aluminum and steel cans are infinitely recyclable without quality loss.',
          description:
              'Lightweight recyclable metal beverage or food container.',
          usageSteps: [
            'Keep unopened cans in a cool pantry.',
            'Rinse empty cans promptly to avoid odors.',
          ],
          cleaningSteps: [
            'Empty remaining contents completely.',
            'Give a quick rinse with water before recycling.',
          ],
          safetySteps: [
            'Watch for sharp edges on pull-tabs or opened lids.',
            'Never place metal cans inside a microwave.',
          ],
          recyclingSteps: [
            'Empty and rinse the can.',
            'Keep non-metal trash out of the can.',
            'Place in the metal or mixed recycling bin.',
          ],
          commonlyUsedIn: [
            'Soda & juice cans',
            'Canned food tins',
          ],
        );
      case 'paper':
        return const _MaterialGuideMeta(
          materialType: 'Paper (PAP 22)',
          recyclingCode: '22',
          recyclingInfo:
              'Clean, dry paper sheets and bags are easily pulped into new paper products.',
          description:
              'Recyclable paper product suitable for standard paper recovery.',
          usageSteps: [
            'Use both sides of office paper before recycling.',
            'Keep paper dry and free from food spills.',
          ],
          cleaningSteps: [
            'Remove plastic windows, clips, or binders.',
            'Separate soiled or wet sheets from clean paper.',
          ],
          safetySteps: [
            'Shred sensitive documents before placing in recycling.',
            'Store away from moisture and heat.',
          ],
          recyclingSteps: [
            'Keep paper dry and uncrumpled where possible.',
            'Remove plastic wrappers or bindings.',
            'Put into the paper recycling bin.',
          ],
          commonlyUsedIn: [
            'Office documents & notebooks',
            'Paper bags & flyers',
          ],
        );
      case 'glass':
      case 'glassware':
        return const _MaterialGuideMeta(
          materialType: 'Glass (GL 70)',
          recyclingCode: '70',
          recyclingInfo:
              'Glass bottles and jars can be recycled endlessly without purity loss.',
          description:
              'Recyclable glass container identified by the AI classifier.',
          usageSteps: [
            'Handle gently and reuse intact jars for dry storage.',
            'Avoid extreme sudden temperature shifts.',
          ],
          cleaningSteps: [
            'Rinse jars and bottles to remove residue.',
            'Remove metal or plastic lids before recycling.',
          ],
          safetySteps: [
            'Do not place broken glass loose in bags; wrap safely.',
            'Keep ceramics and Pyrex separate from bottle glass.',
          ],
          recyclingSteps: [
            'Empty and rinse the glass item.',
            'Remove caps and lids.',
            'Place carefully in the glass recycling bin.',
          ],
          commonlyUsedIn: [
            'Beverage bottles',
            'Food jars & condiments',
          ],
        );
      case 'tissue':
        return const _MaterialGuideMeta(
          materialType: 'Tissue / Soft Paper',
          recyclingCode: 'PAP',
          recyclingInfo:
              'Clean tissue is typically compostable, while soiled tissue goes to general waste.',
          description:
              'Short-fiber soft paper product detected by the AI classifier.',
          usageSteps: [
            'Use sparingly and avoid mixing used tissue with clean paper.',
          ],
          cleaningSteps: [
            'Do not mix food-soiled or wet tissue into paper recycling.',
          ],
          safetySteps: [
            'Dispose of used sanitary tissues in a closed waste bin.',
          ],
          recyclingSteps: [
            'Check local rules: compost clean tissue or use general waste if soiled.',
            'Keep out of clean cardboard and paper streams.',
          ],
          commonlyUsedIn: [
            'Facial tissues',
            'Napkins & paper towels',
          ],
        );
      default:
        return _MaterialGuideMeta(
          materialType: '$label (Class $classId)',
          recyclingCode: '$classId',
          recyclingInfo:
              'Identified as $label. Follow local sorting instructions before recycling.',
          description:
              'Detected recyclable item ($label) classified by the GreenSnap AI service.',
          usageSteps: const [
            'Inspect the packaging label for local sorting rules.',
          ],
          cleaningSteps: const [
            'Empty and lightly rinse before placing in recycling.',
          ],
          safetySteps: const [
            'Handle sharp edges or fragile materials carefully.',
          ],
          recyclingSteps: [
            'Empty and clean the $label item.',
            'Place it into the matching local recycling bin.',
          ],
          commonlyUsedIn: [
            '$label packaging and containers',
          ],
        );
    }
  }
}

class _MaterialGuideMeta {
  final String materialType;
  final String recyclingCode;
  final String recyclingInfo;
  final String description;
  final List<String> usageSteps;
  final List<String> cleaningSteps;
  final List<String> safetySteps;
  final List<String> recyclingSteps;
  final List<String> commonlyUsedIn;

  const _MaterialGuideMeta({
    required this.materialType,
    required this.recyclingCode,
    required this.recyclingInfo,
    required this.description,
    required this.usageSteps,
    required this.cleaningSteps,
    required this.safetySteps,
    required this.recyclingSteps,
    required this.commonlyUsedIn,
  });
}
