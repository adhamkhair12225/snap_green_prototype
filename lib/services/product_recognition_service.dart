import '../models/scan_result_model.dart';

/// Contract for product identification.
/// Future AI image recognition APIs can implement this interface directly.
abstract class ProductRecognitionService {
  Future<ScanResultModel> recognizeProduct(String imagePath);
}

/// Prototype implementation returning sample recyclable product details
/// without claiming live AI recognition.
class PrototypeProductRecognitionService implements ProductRecognitionService {
  int _sampleIndex = 0;

  @override
  Future<ScanResultModel> recognizeProduct(String imagePath) async {
    // Small simulated delay to mirror async API workflow cleanly.
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final scanId = 'scan_${DateTime.now().microsecondsSinceEpoch}';
    final templates = _buildTemplates(scanId, imagePath);
    final selected = templates[_sampleIndex % templates.length];
    _sampleIndex++;
    return selected;
  }

  List<ScanResultModel> _buildTemplates(String scanId, String imagePath) {
    return [
      ScanResultModel.defaultPlasticBottle(
        scanId: scanId,
        imagePath: imagePath,
      ),
      ScanResultModel(
        scanId: scanId,
        imagePath: imagePath,
        productName: 'Aluminum Beverage Can',
        materialType: 'Aluminum (ALU 41)',
        recyclingCode: '41',
        recyclingInfo:
            'Infinitely recyclable metal that saves up to 95% of raw production energy.',
        description:
            'Lightweight aluminum drink container suitable for standard metal recycling streams.',
        usageSteps: const [
          'Drink contents safely and avoid crushing sharp edges.',
          'Keep away from electrical equipment and direct heat.',
        ],
        cleaningSteps: const [
          'Drain leftover liquid completely.',
          'Give a quick rinse with water before recycling.',
        ],
        safetySteps: const [
          'Watch for sharp edges around the pull-tab opening.',
          'Do not microwave aluminum cans.',
        ],
        recyclingSteps: const [
          'Empty and rinse the can.',
          'Do not place non-metal trash inside the can.',
          'Drop into the metal or mixed recycling bin.',
        ],
        commonlyUsedIn: const [
          'Soda & sparkling water cans',
          'Food tins & foil trays',
        ],
        isPrototypeSample: true,
      ),
      ScanResultModel(
        scanId: scanId,
        imagePath: imagePath,
        productName: 'Glass Jar',
        materialType: 'Clear Glass (GL 70)',
        recyclingCode: '70',
        recyclingInfo:
            '100% recyclable endlessly without loss of purity or quality.',
        description:
            'Reusable and recyclable food-grade glass jar with removable metal lid.',
        usageSteps: const [
          'Great for storing dry pantry goods after thorough washing.',
          'Avoid sudden extreme temperature changes to prevent cracking.',
        ],
        cleaningSteps: const [
          'Wash with warm soapy water to remove food residue.',
          'Remove and rinse the metal lid separately.',
        ],
        safetySteps: const [
          'Handle carefully to avoid drops and broken glass.',
          'Never place cracked glass in regular household trash loose.',
        ],
        recyclingSteps: const [
          'Empty and rinse jar cleanly.',
          'Separate the metal lid before placing in the glass bin.',
          'Place intact jar in the glass recycling container.',
        ],
        commonlyUsedIn: const [
          'Sauce & jam jars',
          'Beverage bottles',
        ],
        isPrototypeSample: true,
      ),
    ];
  }
}
