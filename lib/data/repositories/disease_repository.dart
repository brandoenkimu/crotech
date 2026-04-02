import '../models/disease_model.dart';

class DiseaseRepository {
  final Map<String, Disease> _diseaseDatabase = {
    // ==================== TOMATO ====================
    'Tomato - Early Blight': Disease(
      cropType: 'Tomato',
      name: 'Tomato Early Blight',
      description: 'Early blight is a common fungal disease caused by Alternaria solani. Dark spots with concentric rings appear on lower leaves.',
      causes: [
        'Fungus Alternaria solani',
        'Warm, humid conditions',
        'Poor air circulation',
        'Splash water from rain or irrigation',
      ],
      organicTreatments: [
        'Remove infected leaves immediately',
        'Apply copper-based fungicides',
        'Use neem oil spray weekly',
        'Apply compost tea as foliar spray',
      ],
      chemicalTreatments: [
        'Chlorothalonil-based fungicides',
        'Mancozeb fungicides',
        'Apply at first sign of disease',
      ],
      preventionTips: [
        'Use disease-resistant varieties',
        'Practice crop rotation',
        'Water at base of plants, not leaves',
        'Mulch around plants to prevent soil splash',
        'Provide adequate spacing for air circulation',
      ],
      imageUrl: 'assets/images/tomato_early_blight.jpg',
      severity: 'Medium',
      recommendation: 'Act quickly to prevent spread to upper leaves.',
    ),
    'Tomato - Late Blight': Disease(
      cropType: 'Tomato',
      name: 'Tomato Late Blight',
      description: 'Late blight (Phytophthora infestans) causes water-soaked spots that turn brown and papery. Can destroy entire crop rapidly.',
      causes: [
        'Fungus-like organism Phytophthora infestans',
        'Cool, wet weather',
        'Poor air circulation',
        'Infected plant debris',
      ],
      organicTreatments: [
        'Remove and destroy infected plants immediately',
        'Apply copper fungicides preventatively',
        'Use Bacillus subtilis-based products',
      ],
      chemicalTreatments: [
        'Apply fungicides containing chlorothalonil',
        'Use mancozeb or metalaxyl products',
        'Rotate fungicide classes to prevent resistance',
      ],
      preventionTips: [
        'Plant resistant varieties',
        'Ensure good air circulation',
        'Avoid overhead watering',
        'Remove plant debris at season end',
        'Monitor weather forecasts for favorable conditions',
      ],
      imageUrl: 'assets/images/tomato_late_blight.jpg',
      severity: 'High',
      recommendation: 'Destroy infected plants immediately to prevent spread.',
    ),
    'Tomato - Healthy': Disease(
      cropType: 'Tomato',
      name: 'Healthy Tomato Plant',
      description: 'Your tomato plant is healthy with no disease symptoms. Continue good care.',
      causes: [],
      organicTreatments: [
        'Continue regular care routine',
        'Monitor for pests regularly',
        'Maintain proper watering schedule',
      ],
      chemicalTreatments: [],
      preventionTips: [
        'Water consistently',
        'Provide adequate sunlight',
        'Use balanced fertilizer',
        'Maintain good air circulation',
        'Inspect plants weekly',
      ],
      imageUrl: 'assets/images/healthy_tomato.jpg',
      severity: 'Low',
      recommendation: 'Keep up the good practices to maintain plant health.',
    ),
    'Tomato - Mosaic Virus': Disease(
      cropType: 'Tomato',
      name: 'Tomato Mosaic Virus',
      description: 'Causes mottled yellow-green leaves, stunted growth, and reduced fruit yield. Highly contagious.',
      causes: [
        'Tobacco mosaic virus (TMV)',
        'Contaminated seeds or tools',
        'Insect vectors (aphids)',
        'Infected plant debris',
      ],
      organicTreatments: [
        'Remove infected plants',
        'Disinfect tools with bleach solution',
        'Control aphids with neem oil',
        'Use virus-free seeds',
      ],
      chemicalTreatments: [
        'No chemical cure – focus on prevention',
        'Use resistant varieties',
      ],
      preventionTips: [
        'Use certified virus-free seeds',
        'Wash hands before handling plants',
        'Control aphid populations',
        'Rotate crops (avoid solanaceous plants for 2 years)',
      ],
      imageUrl: 'assets/images/tomato_mosaic_virus.jpg',
      severity: 'High',
      recommendation: 'Remove and destroy infected plants; do not compost.',
    ),
    'Tomato - Yellow Leaf Curl Virus': Disease(
      cropType: 'Tomato',
      name: 'Tomato Yellow Leaf Curl Virus',
      description: 'Leaves curl upward, turn yellow, and plant growth is stunted. Transmitted by whiteflies.',
      causes: [
        'Tomato yellow leaf curl virus (TYLCV)',
        'Whitefly (Bemisia tabaci) infestation',
        'Infected transplants',
      ],
      organicTreatments: [
        'Use reflective mulches to repel whiteflies',
        'Apply neem oil or insecticidal soap',
        'Remove infected plants',
      ],
      chemicalTreatments: [
        'Insecticides for whitefly control (imidacloprid)',
        'No cure for the virus itself',
      ],
      preventionTips: [
        'Use resistant varieties',
        'Install fine mesh netting over young plants',
        'Monitor and control whiteflies early',
        'Remove weed hosts',
      ],
      imageUrl: 'assets/images/tomato_yellow_leaf_curl.jpg',
      severity: 'High',
      recommendation: 'Focus on whitefly control; remove infected plants immediately.',
    ),

    // ==================== POTATO ====================
    'Potato - Early Blight': Disease(
      cropType: 'Potato',
      name: 'Potato Early Blight',
      description: 'Dark, target-like lesions on leaves and stems. Caused by Alternaria solani.',
      causes: [
        'Fungus Alternaria solani',
        'Warm, humid conditions',
        'Stressed plants',
        'Wet foliage',
      ],
      organicTreatments: [
        'Remove infected foliage',
        'Apply copper-based fungicides',
        'Use compost tea as foliar spray',
        'Neem oil applications',
      ],
      chemicalTreatments: [
        'Chlorothalonil fungicides',
        'Mancozeb products',
        'Azoxystrobin treatments',
      ],
      preventionTips: [
        'Use certified seed potatoes',
        'Rotate crops (avoid solanaceous crops)',
        'Avoid overhead irrigation',
        'Maintain proper plant spacing',
        'Remove crop debris after harvest',
      ],
      imageUrl: 'assets/images/potato_early_blight.jpg',
      severity: 'Medium',
      recommendation: 'Apply fungicides early in the season.',
    ),
    'Potato - Late Blight': Disease(
      cropType: 'Potato',
      name: 'Potato Late Blight',
      description: 'Water-soaked lesions on leaves and stems; tubers develop dark, shrunken areas. Caused by Phytophthora infestans.',
      causes: [
        'Phytophthora infestans',
        'Cool, wet weather',
        'High humidity',
        'Infected tubers',
      ],
      organicTreatments: [
        'Destroy infected plants immediately',
        'Apply copper fungicides',
        'Use resistant varieties',
      ],
      chemicalTreatments: [
        'Fungicides containing chlorothalonil',
        'Mancozeb products',
        'Metalaxyl treatments',
      ],
      preventionTips: [
        'Plant resistant varieties',
        'Use disease-free seed tubers',
        'Avoid overhead watering',
        'Proper plant spacing',
        'Remove volunteer potatoes',
      ],
      imageUrl: 'assets/images/potato_late_blight.jpg',
      severity: 'High',
      recommendation: 'Destroy infected plants; do not store affected tubers.',
    ),
    'Potato - Healthy': Disease(
      cropType: 'Potato',
      name: 'Healthy Potato Plant',
      description: 'Your potato plant is healthy with no disease symptoms.',
      causes: [],
      organicTreatments: [
        'Continue regular care',
        'Monitor for Colorado potato beetle',
        'Maintain consistent soil moisture',
      ],
      chemicalTreatments: [],
      preventionTips: [
        'Hill soil around stems',
        'Consistent watering',
        'Balanced fertilization',
        'Crop rotation',
      ],
      imageUrl: 'assets/images/healthy_potato.jpg',
      severity: 'Low',
      recommendation: 'Continue good practices for a bountiful harvest.',
    ),
    'Potato - Virus Y': Disease(
      cropType: 'Potato',
      name: 'Potato Virus Y (PVY)',
      description: 'Leaves show mosaic patterns, crinkling, and necrosis. Reduces tuber yield and quality.',
      causes: [
        'Potato virus Y',
        'Transmitted by aphids',
        'Infected seed potatoes',
      ],
      organicTreatments: [
        'Remove infected plants',
        'Control aphids with insecticidal soap',
        'Use certified virus-free seed',
      ],
      chemicalTreatments: [
        'Insecticides to control aphid vectors',
        'No cure for the virus',
      ],
      preventionTips: [
        'Use certified virus-free seed potatoes',
        'Monitor and control aphids',
        'Rogue out infected plants',
        'Avoid planting near other solanaceous crops',
      ],
      imageUrl: 'assets/images/potato_virus_y.jpg',
      severity: 'High',
      recommendation: 'Remove infected plants to prevent spread.',
    ),
    'Potato - Scab': Disease(
      cropType: 'Potato',
      name: 'Potato Scab',
      description: 'Corky, raised lesions on tuber surface. Caused by Streptomyces bacteria.',
      causes: [
        'Streptomyces scabies',
        'Alkaline soil (pH > 5.2)',
        'Dry soil conditions during tuber formation',
      ],
      organicTreatments: [
        'Maintain soil pH below 5.2 (use sulfur)',
        'Apply green manure (rye, soybean)',
        'Irrigate consistently during tuber development',
      ],
      chemicalTreatments: [
        'No effective chemical treatment',
        'Soil fumigation in severe cases',
      ],
      preventionTips: [
        'Plant resistant varieties',
        'Avoid alkaline soils',
        'Maintain consistent soil moisture',
        'Rotate with non-host crops (cereals)',
      ],
      imageUrl: 'assets/images/potato_scab.jpg',
      severity: 'Medium',
      recommendation: 'Focus on soil pH and moisture management.',
    ),

    // ==================== MAIZE ====================
    'Maize - Common Rust': Disease(
      cropType: 'Maize',
      name: 'Maize Common Rust',
      description: 'Reddish-brown pustules on leaves. Caused by Puccinia sorghi.',
      causes: [
        'Fungus Puccinia sorghi',
        'Cool, humid conditions',
        'Dew or light rain',
      ],
      organicTreatments: [
        'Plant resistant hybrids',
        'Remove infected leaves if possible',
        'Apply sulfur-based fungicides',
        'Use neem oil',
      ],
      chemicalTreatments: [
        'Azoxystrobin fungicides',
        'Pyraclostrobin products',
        'Strobilurin-based treatments',
      ],
      preventionTips: [
        'Use resistant varieties',
        'Crop rotation',
        'Proper spacing for air flow',
        'Manage weeds that may harbor rust',
      ],
      imageUrl: 'assets/images/maize_common_rust.jpg',
      severity: 'Medium',
      recommendation: 'Apply fungicide if rust appears before tasseling.',
    ),
    'Maize - Gray Leaf Spot': Disease(
      cropType: 'Maize',
      name: 'Maize Gray Leaf Spot',
      description: 'Long, rectangular gray lesions on leaves, reducing photosynthesis.',
      causes: [
        'Fungus Cercospora zeae-maydis',
        'Warm, humid conditions',
        'Continuous corn planting',
        'High residue on soil surface',
      ],
      organicTreatments: [
        'Tillage to bury residue',
        'Crop rotation',
        'Use resistant hybrids',
      ],
      chemicalTreatments: [
        'Strobilurin fungicides',
        'Triazole fungicides',
        'Apply at tasseling stage',
      ],
      preventionTips: [
        'Rotate crops (avoid corn after corn)',
        'Use disease-resistant hybrids',
        'Manage residue (tillage or decomposition)',
        'Fungicide application at early tasseling',
      ],
      imageUrl: 'assets/images/maize_gray_leaf_spot.jpg',
      severity: 'High',
      recommendation: 'Rotate crops and use resistant hybrids.',
    ),
    'Maize - Healthy': Disease(
      cropType: 'Maize',
      name: 'Healthy Maize Plant',
      description: 'Your maize plant is healthy and disease-free.',
      causes: [],
      organicTreatments: [
        'Maintain proper nutrition',
        'Monitor for pests (corn borers)',
        'Ensure adequate water',
      ],
      chemicalTreatments: [],
      preventionTips: [
        'Proper planting density',
        'Balanced fertilization',
        'Weed management',
        'Crop rotation',
      ],
      imageUrl: 'assets/images/healthy_maize.jpg',
      severity: 'Low',
      recommendation: 'Continue good agronomic practices.',
    ),
    'Maize - Streak Virus': Disease(
      cropType: 'Maize',
      name: 'Maize Streak Virus',
      description: 'Yellow streaks along leaf veins, stunted growth. Transmitted by leafhoppers.',
      causes: [
        'Maize streak virus (MSV)',
        'Leafhopper vectors (Cicadulina spp.)',
        'Infected volunteer plants',
      ],
      organicTreatments: [
        'Remove infected plants',
        'Control leafhoppers with neem oil',
        'Use barrier crops',
      ],
      chemicalTreatments: [
        'Insecticides for leafhopper control (imidacloprid)',
        'No cure for the virus',
      ],
      preventionTips: [
        'Plant resistant varieties',
        'Control leafhoppers early',
        'Remove volunteer maize plants',
        'Rotate with non-host crops',
      ],
      imageUrl: 'assets/images/maize_streak_virus.jpg',
      severity: 'High',
      recommendation: 'Use resistant varieties and control leafhoppers.',
    ),
    'Maize - Lethal Necrosis': Disease(
      cropType: 'Maize',
      name: 'Maize Lethal Necrosis',
      description: 'Rapid yellowing, drying, and death of leaves. Caused by co-infection of two viruses.',
      causes: [
        'Maize chlorotic mottle virus (MCMV) + potyvirus',
        'Thrips and beetle vectors',
        'Infected seeds',
      ],
      organicTreatments: [
        'Remove infected plants',
        'Control thrips and beetles with neem oil',
        'Use certified virus-free seeds',
      ],
      chemicalTreatments: [
        'Insecticides for vector control',
        'No cure once infected',
      ],
      preventionTips: [
        'Use resistant varieties',
        'Control thrips and beetles',
        'Avoid planting near infected fields',
        'Crop rotation (avoid maize for 2 years)',
      ],
      imageUrl: 'assets/images/maize_lethal_necrosis.jpg',
      severity: 'High',
      recommendation: 'Immediately destroy infected plants; use resistant varieties.',
    ),

    // ==================== APPLE ====================
    'Apple - Apple Scab': Disease(
      cropType: 'Apple',
      name: 'Apple Scab',
      description: 'Olive-green to black spots on leaves and fruit, leading to premature leaf drop.',
      causes: [
        'Fungus Venturia inaequalis',
        'Wet spring weather',
        'High humidity',
        'Overwintering infected leaves',
      ],
      organicTreatments: [
        'Rake and destroy fallen leaves',
        'Apply sulfur sprays',
        'Use lime sulfur during dormancy',
        'Bordeaux mixture',
      ],
      chemicalTreatments: [
        'Fungicides containing myclobutanil',
        'Captan sprays',
        'Propiconazole products',
      ],
      preventionTips: [
        'Plant resistant varieties',
        'Prune trees for good air circulation',
        'Sanitize fallen leaves',
        'Apply fungicides at green tip stage',
        'Maintain tree vigor with proper nutrition',
      ],
      imageUrl: 'assets/images/apple_scab.jpg',
      severity: 'Medium',
      recommendation: 'Apply fungicides at green tip and continue through petal fall.',
    ),
    'Apple - Cedar Apple Rust': Disease(
      cropType: 'Apple',
      name: 'Cedar Apple Rust',
      description: 'Bright orange-yellow spots on leaves and fruit. Requires alternate host (cedar).',
      causes: [
        'Fungus Gymnosporangium juniperi-virginianae',
        'Alternate host: Eastern red cedar',
        'Wet spring conditions',
        'Windborne spores',
      ],
      organicTreatments: [
        'Remove nearby cedar trees (if possible)',
        'Apply sulfur sprays',
        'Copper fungicides',
      ],
      chemicalTreatments: [
        'Myclobutanil fungicides',
        'Fenarimol products',
        'Protectant fungicides like mancozeb',
      ],
      preventionTips: [
        'Plant resistant varieties',
        'Remove galls from cedar trees in winter',
        'Apply fungicides from pink bud through petal fall',
        'Maintain proper tree spacing',
      ],
      imageUrl: 'assets/images/cedar_apple_rust.jpg',
      severity: 'Medium',
      recommendation: 'Remove cedars within 2 miles if possible.',
    ),
    'Apple - Healthy': Disease(
      cropType: 'Apple',
      name: 'Healthy Apple Tree',
      description: 'Your apple tree is healthy with no disease symptoms.',
      causes: [],
      organicTreatments: [
        'Regular pruning',
        'Monitor for pests',
        'Maintain soil fertility',
      ],
      chemicalTreatments: [],
      preventionTips: [
        'Prune annually for structure and air flow',
        'Clean up fallen fruit and leaves',
        'Apply dormant oil in late winter',
        'Proper irrigation management',
      ],
      imageUrl: 'assets/images/healthy_apple.jpg',
      severity: 'Low',
      recommendation: 'Continue good orchard management.',
    ),
    'Apple - Powdery Mildew': Disease(
      cropType: 'Apple',
      name: 'Apple Powdery Mildew',
      description: 'White powdery coating on leaves, shoots, and blossoms. Stunts growth.',
      causes: [
        'Fungus Podosphaera leucotricha',
        'Warm, dry days and cool nights',
        'High humidity',
        'Dense growth',
      ],
      organicTreatments: [
        'Prune infected shoots',
        'Apply sulfur or potassium bicarbonate',
        'Use neem oil',
      ],
      chemicalTreatments: [
        'Myclobutanil or trifloxystrobin',
        'Sulfur-based fungicides',
      ],
      preventionTips: [
        'Plant resistant varieties',
        'Prune for good air circulation',
        'Avoid excess nitrogen fertilizer',
        'Apply preventative fungicides at green tip',
      ],
      imageUrl: 'assets/images/apple_powdery_mildew.jpg',
      severity: 'Medium',
      recommendation: 'Prune infected shoots and apply sulfur early.',
    ),
    'Apple - Fire Blight': Disease(
      cropType: 'Apple',
      name: 'Fire Blight',
      description: 'Blighted shoots that look scorched, with a shepherd’s crook shape. Caused by bacteria.',
      causes: [
        'Bacterium Erwinia amylovora',
        'Warm, humid spring weather',
        'Insects (bees, ants) and rain splash',
        'Pruning wounds',
      ],
      organicTreatments: [
        'Prune infected branches 12-18 inches below visible symptoms',
        'Apply copper sprays during bloom',
        'Use biological control (BlightBan)',
      ],
      chemicalTreatments: [
        'Streptomycin or oxytetracycline sprays during bloom',
        'No cure after infection',
      ],
      preventionTips: [
        'Plant resistant varieties',
        'Avoid heavy nitrogen fertilization',
        'Sterilize pruning tools between cuts',
        'Remove infected wood promptly',
      ],
      imageUrl: 'assets/images/apple_fire_blight.jpg',
      severity: 'High',
      recommendation: 'Prune out infected branches immediately; disinfect tools.',
    ),
  };

  // Get disease details by name (full key, e.g., "Tomato - Early Blight")
  Disease? getDiseaseByName(String diseaseName) {
    return _diseaseDatabase[diseaseName];
  }

  // Get disease details given crop and disease name (e.g., crop="Tomato", diseaseName="Early Blight")
  Disease? getDiseaseForCrop(String crop, String diseaseName) {
    final key = '$crop - $diseaseName';
    return _diseaseDatabase[key];
  }

  // Get all diseases for a specific crop type
  List<Disease> getDiseasesByCropType(String cropType) {
    return _diseaseDatabase.values
        .where((disease) => disease.cropType == cropType)
        .toList();
  }

  // Get all diseases
  List<Disease> getAllDiseases() {
    return _diseaseDatabase.values.toList();
  }

  // Add or update disease
  void addDisease(String key, Disease disease) {
    _diseaseDatabase[key] = disease;
  }

  // Search diseases by name or crop type
  List<Disease> searchDiseases(String query) {
    final lowerQuery = query.toLowerCase();
    return _diseaseDatabase.values
        .where((disease) =>
            disease.name.toLowerCase().contains(lowerQuery) ||
            disease.cropType.toLowerCase().contains(lowerQuery))
        .toList();
  }
}