import 'package:material_ui/material_ui.dart';

/// Represents a volumetric disc/ring layer rendered inside the 3D dish stage.
@immutable
class Food3dLayer {
  const Food3dLayer({
    required this.id,
    required this.yOffset,
    required this.thickness,
    required this.radiusX,
    required this.radiusZ,
    required this.topColor,
    required this.sideColor,
    this.rimColor,
    this.offsetX = 0,
    this.offsetZ = 0,
  });

  final String id;
  final double yOffset;
  final double thickness;
  final double radiusX;
  final double radiusZ;
  final Color topColor;
  final Color sideColor;
  final Color? rimColor;
  final double offsetX;
  final double offsetZ;
}

/// Interactive nutrient hotspot pinned in 3D space around a showcase dish.
@immutable
class Food3dHotspot {
  const Food3dHotspot({
    required this.id,
    required this.labelVi,
    required this.labelEn,
    required this.metric,
    required this.noteVi,
    required this.noteEn,
    required this.accentColor,
    required this.x,
    required this.y,
    required this.z,
  });

  final String id;
  final String labelVi;
  final String labelEn;
  final String metric;
  final String noteVi;
  final String noteEn;
  final Color accentColor;
  final double x;
  final double y;
  final double z;

  String labelFor(String langCode) => langCode == 'en' ? labelEn : labelVi;
  String noteFor(String langCode) => langCode == 'en' ? noteEn : noteVi;
}

@immutable
class Food3dSpecimen {
  const Food3dSpecimen({
    required this.id,
    required this.nameVi,
    required this.nameEn,
    required this.servingLabel,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.layers,
    required this.hotspots,
  });

  final String id;
  final String nameVi;
  final String nameEn;
  final String servingLabel;
  final int calories;
  final int proteinG;
  final int carbsG;
  final int fatG;
  final double fiberG;
  final List<Food3dLayer> layers;
  final List<Food3dHotspot> hotspots;

  String nameFor(String langCode) => langCode == 'en' ? nameEn : nameVi;
}

/// Three illustrative showcase nutrition specimens (NOT 2D-to-3D volume scans).
const List<Food3dSpecimen> kShowcaseFood3dSpecimens = <Food3dSpecimen>[
  Food3dSpecimen(
    id: 'pho_bo',
    nameVi: 'Phở Bò Tái',
    nameEn: 'Rare Beef Pho',
    servingLabel: '1 tô (520 g)',
    calories: 460,
    proteinG: 31,
    carbsG: 54,
    fatG: 12,
    fiberG: 3.2,
    layers: <Food3dLayer>[
      Food3dLayer(
        id: 'bowl_base',
        yOffset: -0.62,
        thickness: 0.24,
        radiusX: 0.88,
        radiusZ: 0.88,
        topColor: Color(0xFFEDF2EE),
        sideColor: Color(0xFFB7C7BC),
        rimColor: Color(0xFFFFFFFF),
      ),
      Food3dLayer(
        id: 'bowl_wall',
        yOffset: -0.34,
        thickness: 0.42,
        radiusX: 1.08,
        radiusZ: 1.08,
        topColor: Color(0xFFE4EBE6),
        sideColor: Color(0xFF9FB4A6),
        rimColor: Color(0xFFFFFFFF),
      ),
      Food3dLayer(
        id: 'noodle_bed',
        yOffset: -0.02,
        thickness: 0.16,
        radiusX: 0.90,
        radiusZ: 0.90,
        topColor: Color(0xFFF6EFE0),
        sideColor: Color(0xFFD6C8AE),
      ),
      Food3dLayer(
        id: 'broth',
        yOffset: 0.10,
        thickness: 0.12,
        radiusX: 0.98,
        radiusZ: 0.98,
        topColor: Color(0xFFD19A53),
        sideColor: Color(0xFFA57234),
        rimColor: Color(0xFFF5D8A8),
      ),
      Food3dLayer(
        id: 'beef_slices',
        yOffset: 0.24,
        thickness: 0.10,
        radiusX: 0.52,
        radiusZ: 0.42,
        offsetX: -0.22,
        offsetZ: 0.14,
        topColor: Color(0xFFB55D54),
        sideColor: Color(0xFF813933),
        rimColor: Color(0xFFE29D94),
      ),
      Food3dLayer(
        id: 'herbs',
        yOffset: 0.30,
        thickness: 0.08,
        radiusX: 0.38,
        radiusZ: 0.34,
        offsetX: 0.28,
        offsetZ: -0.16,
        topColor: Color(0xFF3E9C64),
        sideColor: Color(0xFF23663E),
        rimColor: Color(0xFF86D3A0),
      ),
    ],
    hotspots: <Food3dHotspot>[
      Food3dHotspot(
        id: 'protein',
        labelVi: 'Thịt bò tái',
        labelEn: 'Lean rare beef',
        metric: '31 g Protein',
        noteVi: 'Cung cấp đạm hoàn chỉnh, sắt heme và vitamin B12.',
        noteEn: 'Complete protein rich in heme iron and vitamin B12.',
        accentColor: Color(0xFF2B8A57),
        x: -0.35,
        y: 0.38,
        z: 0.25,
      ),
      Food3dHotspot(
        id: 'carbs',
        labelVi: 'Bánh phở',
        labelEn: 'Rice noodles',
        metric: '54 g Carbs',
        noteVi: 'Nguồn tinh bột dễ tiêu hóa, cung cấp năng lượng nhanh.',
        noteEn: 'Light, digestible starch base providing steady fuel.',
        accentColor: Color(0xFFC98A2E),
        x: 0.05,
        y: 0.12,
        z: -0.78,
      ),
      Food3dHotspot(
        id: 'fiber',
        labelVi: 'Rau thơm & hành',
        labelEn: 'Fresh herbs & scallions',
        metric: '3.2 g Fiber',
        noteVi: 'Bổ sung chất xơ, vitamin C và chất chống oxy hóa nhẹ.',
        noteEn: 'Adds light fiber, vitamin C, and botanical aromatics.',
        accentColor: Color(0xFF86D3A0),
        x: 0.42,
        y: 0.44,
        z: -0.18,
      ),
    ],
  ),
  Food3dSpecimen(
    id: 'com_ga',
    nameVi: 'Cơm Gà Áp Chảo',
    nameEn: 'Seared Chicken Bowl',
    servingLabel: '1 phần (440 g)',
    calories: 540,
    proteinG: 42,
    carbsG: 52,
    fatG: 16,
    fiberG: 6.4,
    layers: <Food3dLayer>[
      Food3dLayer(
        id: 'plate',
        yOffset: -0.45,
        thickness: 0.18,
        radiusX: 1.12,
        radiusZ: 1.12,
        topColor: Color(0xFFF3F6F4),
        sideColor: Color(0xFFB5C4BA),
        rimColor: Color(0xFFFFFFFF),
      ),
      Food3dLayer(
        id: 'brown_rice',
        yOffset: -0.14,
        thickness: 0.24,
        radiusX: 0.62,
        radiusZ: 0.56,
        offsetX: -0.26,
        offsetZ: 0.14,
        topColor: Color(0xFFD9BE98),
        sideColor: Color(0xFFAE9068),
      ),
      Food3dLayer(
        id: 'broccoli',
        yOffset: -0.02,
        thickness: 0.22,
        radiusX: 0.46,
        radiusZ: 0.44,
        offsetX: 0.44,
        offsetZ: -0.16,
        topColor: Color(0xFF2D8A51),
        sideColor: Color(0xFF1B5B34),
        rimColor: Color(0xFF86D3A0),
      ),
      Food3dLayer(
        id: 'chicken',
        yOffset: 0.18,
        thickness: 0.20,
        radiusX: 0.52,
        radiusZ: 0.36,
        offsetX: -0.08,
        offsetZ: -0.26,
        topColor: Color(0xFFD4965D),
        sideColor: Color(0xFF9E6533),
        rimColor: Color(0xFFF1C696),
      ),
      Food3dLayer(
        id: 'sauce',
        yOffset: 0.30,
        thickness: 0.06,
        radiusX: 0.32,
        radiusZ: 0.22,
        offsetX: -0.08,
        offsetZ: -0.26,
        topColor: Color(0xFF8B4B24),
        sideColor: Color(0xFF5D2F15),
      ),
    ],
    hotspots: <Food3dHotspot>[
      Food3dHotspot(
        id: 'chicken_protein',
        labelVi: 'Ức gà áp chảo',
        labelEn: 'Seared chicken breast',
        metric: '42 g Protein',
        noteVi: 'Tối ưu phục hồi cơ bắp với lượng chất béo bão hòa thấp.',
        noteEn: 'High lean protein supporting recovery with low sat. fat.',
        accentColor: Color(0xFFD4965D),
        x: -0.12,
        y: 0.44,
        z: -0.28,
      ),
      Food3dHotspot(
        id: 'rice_carbs',
        labelVi: 'Cơm gạo lứt',
        labelEn: 'Brown rice base',
        metric: '52 g Carbs',
        noteVi: 'Giải phóng năng lượng ổn định nhờ chỉ số đường huyết vừa.',
        noteEn: 'Sustained energy release with intact bran nutrients.',
        accentColor: Color(0xFFC9A675),
        x: -0.45,
        y: 0.08,
        z: 0.38,
      ),
      Food3dHotspot(
        id: 'broccoli_fiber',
        labelVi: 'Bông cải xanh',
        labelEn: 'Steamed broccoli',
        metric: '6.4 g Fiber',
        noteVi: 'Giàu vitamin K, folate và kali hỗ trợ chuyển hóa.',
        noteEn: 'Packed with vitamin K, folate, and potassium.',
        accentColor: Color(0xFF86D3A0),
        x: 0.56,
        y: 0.24,
        z: -0.14,
      ),
    ],
  ),
  Food3dSpecimen(
    id: 'salad_bo',
    nameVi: 'Salad Ức Gà & Bơ',
    nameEn: 'Chicken Avocado Salad',
    servingLabel: '1 tô (360 g)',
    calories: 390,
    proteinG: 29,
    carbsG: 18,
    fatG: 22,
    fiberG: 8.6,
    layers: <Food3dLayer>[
      Food3dLayer(
        id: 'ceramic_bowl',
        yOffset: -0.50,
        thickness: 0.28,
        radiusX: 1.06,
        radiusZ: 1.06,
        topColor: Color(0xFFE7EEE9),
        sideColor: Color(0xFFA2B6A9),
        rimColor: Color(0xFFFFFFFF),
      ),
      Food3dLayer(
        id: 'greens',
        yOffset: -0.12,
        thickness: 0.28,
        radiusX: 0.94,
        radiusZ: 0.94,
        topColor: Color(0xFF3E915B),
        sideColor: Color(0xFF1F5D35),
        rimColor: Color(0xFF86D3A0),
      ),
      Food3dLayer(
        id: 'avocado',
        yOffset: 0.16,
        thickness: 0.14,
        radiusX: 0.44,
        radiusZ: 0.36,
        offsetX: 0.32,
        offsetZ: 0.18,
        topColor: Color(0xFFA4D46E),
        sideColor: Color(0xFF6A9E3C),
        rimColor: Color(0xFFD4F2B0),
      ),
      Food3dLayer(
        id: 'grilled_strips',
        yOffset: 0.22,
        thickness: 0.14,
        radiusX: 0.44,
        radiusZ: 0.30,
        offsetX: -0.28,
        offsetZ: -0.14,
        topColor: Color(0xFFE1B584),
        sideColor: Color(0xFFB38654),
      ),
      Food3dLayer(
        id: 'tomatoes',
        yOffset: 0.28,
        thickness: 0.10,
        radiusX: 0.24,
        radiusZ: 0.24,
        offsetX: 0.04,
        offsetZ: -0.44,
        topColor: Color(0xFFE05A4F),
        sideColor: Color(0xFFA93830),
        rimColor: Color(0xFFF7A29B),
      ),
    ],
    hotspots: <Food3dHotspot>[
      Food3dHotspot(
        id: 'avocado_fat',
        labelVi: 'Bơ sáp',
        labelEn: 'Fresh avocado',
        metric: '22 g Good Fat',
        noteVi:
            'Chất béo không bão hòa đơn giúp hấp thu vitamin tan trong dầu.',
        noteEn: 'Monounsaturated fat aiding fat-soluble vitamin uptake.',
        accentColor: Color(0xFFA4D46E),
        x: 0.42,
        y: 0.34,
        z: 0.24,
      ),
      Food3dHotspot(
        id: 'greens_fiber',
        labelVi: 'Rau xà lách & cải mầm',
        labelEn: 'Mixed greens',
        metric: '8.6 g Fiber',
        noteVi: 'Hỗ trợ hệ vi sinh đường ruột và tạo cảm giác no lâu.',
        noteEn: 'Supports gut health and prolonged satiety.',
        accentColor: Color(0xFF86D3A0),
        x: -0.02,
        y: 0.06,
        z: 0.72,
      ),
      Food3dHotspot(
        id: 'salad_protein',
        labelVi: 'Ức gà nướng',
        labelEn: 'Grilled chicken',
        metric: '29 g Protein',
        noteVi: 'Cân bằng macro cho bữa trưa hoặc bữa tối nhẹ.',
        noteEn: 'Balanced lean protein for a light lunch or dinner.',
        accentColor: Color(0xFFE1B584),
        x: -0.36,
        y: 0.40,
        z: -0.18,
      ),
    ],
  ),
];
