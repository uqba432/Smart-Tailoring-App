import 'dart:math';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

// --------------------------------------------------
// LUXURY THEME COLORS
// --------------------------------------------------

const Color _backgroundColor = Color(0xFF111827);
const Color _cardColor = Color(0xFF1F2937);
const Color _goldColor = Color(0xFFC6A56B);
const Color _ivoryColor = Color(0xFFF5F1E8);

// Beige fabric model cards
const Color _beigeCardColor = Color(0xFFE9DDC9);
const Color _beigeDarkColor = Color(0xFF3E3429);
const Color _beigeMutedColor = Color(0xFF756653);

// --------------------------------------------------
// FABRIC MODEL
// --------------------------------------------------

class Fabric {
  final String name;
  final int price;
  final List<String> fabricTypes;
  final List<String> colors;
  final List<String> textures;
  final String? modelPath;

  const Fabric({
    required this.name,
    required this.price,
    required this.fabricTypes,
    required this.colors,
    required this.textures,
    this.modelPath,
  });

  int get discountedPrice => (price * 0.8).round();
}

// --------------------------------------------------
// TAILOR MODEL
// --------------------------------------------------

class TailorInfo {
  final String uid;
  final String name;
  final String email;

  const TailorInfo({
    required this.uid,
    required this.name,
    required this.email,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is TailorInfo && other.uid == uid;

  @override
  int get hashCode => uid.hashCode;
}

// --------------------------------------------------
// FABRICS SCREEN
// --------------------------------------------------

class FabricsScreen extends StatefulWidget {
  const FabricsScreen({super.key});

  @override
  State<FabricsScreen> createState() => _FabricsScreenState();
}

class _FabricsScreenState extends State<FabricsScreen> {
  static const String _tailorsCollection = 'tailors';
  static const String _ordersCollection = 'orders';

  static const String _tailorNameField = 'name';
  static const String _tailorUidField = 'uid';
  static const String _tailorEmailField = 'email';

  final List<Fabric> fabrics = const [
    Fabric(
      name: 'MEN COAT',
      price: 5800,
      fabricTypes: ['Classic Formal', 'Vintage Style', 'Business Attire'],
      colors: ['Charcoal Grey', 'Navy Blue', 'Camel Brown'],
      textures: ['Plain Fabric', 'Arrow Design', 'Box Design'],
      modelPath: '/assets/assets/models/coat.glb',
    ),
    Fabric(
      name: 'FORMAL SHIRT',
      price: 1800,
      fabricTypes: ['Office Standard', 'Smart Casual', 'Evening Wear'],
      colors: ['Sky Blue', 'White', 'Light Pink'],
      textures: ['Solid', 'Fine lining', 'Oxford Cloth'],
      modelPath: '/assets/assets/models/shirt.glb',
    ),
    Fabric(
      name: 'KURTA',
      price: 2000,
      fabricTypes: ['Pakistani Style', 'Casual', 'Festive Wear'],
      colors: ['Black', 'Maroon', 'Off-White'],
      textures: ['Plain', 'Printed', 'Chikan'],
      modelPath: '/assets/assets/models/kurta2.glb',
    ),
    Fabric(
      name: 'LADIES LONG SHIRT',
      price: 3800,
      fabricTypes: [
        'Modern Traditional',
        'Colorful Casual Style',
        'Party Wear',
      ],
      colors: ['Sunshine Yellow', 'Olive Green', 'Royal Blue'],
      textures: ['Smooth', 'Crinkle', 'Floral Print'],
      modelPath: '/assets/assets/models/ladies2.glb',
    ),
  ];

  final _formKey = GlobalKey<FormState>();

  final TextEditingController chestController = TextEditingController();
  final TextEditingController waistController = TextEditingController();
  final TextEditingController lengthController = TextEditingController();
  final TextEditingController armController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController estimatedDeliveryDateController =
      TextEditingController();

  String chestUnit = 'in';
  String waistUnit = 'in';
  String lengthUnit = 'in';
  String armUnit = 'in';

  Fabric? selectedFabric;
  String? selectedFabricType;
  String? selectedColor;
  String? selectedTexture;

  TailorInfo? selectedTailorInfo;

  List<TailorInfo> tailors = [];

  bool isLoadingTailors = true;
  bool tailorLoadingError = false;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    fetchTailors();
  }

  @override
  void dispose() {
    chestController.dispose();
    waistController.dispose();
    lengthController.dispose();
    armController.dispose();
    addressController.dispose();
    phoneController.dispose();
    estimatedDeliveryDateController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // FETCH TAILORS
  // --------------------------------------------------

  Future<void> fetchTailors() async {
    if (mounted) {
      setState(() {
        isLoadingTailors = true;
        tailorLoadingError = false;
      });
    }

    try {
      final snapshot =
          await FirebaseFirestore.instance.collection(_tailorsCollection).get();

      final List<TailorInfo> loadedTailors =
          snapshot.docs.map((doc) {
            final data = doc.data();

            return TailorInfo(
              uid: (data[_tailorUidField] ?? doc.id).toString(),
              name: (data[_tailorNameField] ?? 'Unnamed Tailor').toString(),
              email: (data[_tailorEmailField] ?? 'No Email').toString(),
            );
          }).toList();

      if (!mounted) return;

      setState(() {
        tailors = loadedTailors;
        isLoadingTailors = false;
        tailorLoadingError = false;
      });
    } catch (e) {
      debugPrint('Tailor fetch error: $e');

      if (!mounted) return;

      setState(() {
        isLoadingTailors = false;
        tailorLoadingError = true;
      });
    }
  }

  // --------------------------------------------------
  // ORDER ID
  // --------------------------------------------------

  String generateOrderId() {
    final random = Random();
    final number = random.nextInt(9000) + 1000;
    return 'ORD$number';
  }

  // --------------------------------------------------
  // DATE PICKER
  // --------------------------------------------------

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _goldColor,
              onPrimary: _backgroundColor,
              surface: _cardColor,
              onSurface: _ivoryColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedDate != null && mounted) {
      final formattedDate =
          '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}';

      setState(() {
        estimatedDeliveryDateController.text = formattedDate;
      });
    }
  }

  // --------------------------------------------------
  // RESET FORM
  // --------------------------------------------------

  void resetForm() {
    chestController.clear();
    waistController.clear();
    lengthController.clear();
    armController.clear();
    addressController.clear();
    phoneController.clear();
    estimatedDeliveryDateController.clear();

    chestUnit = 'in';
    waistUnit = 'in';
    lengthUnit = 'in';
    armUnit = 'in';

    selectedFabric = null;
    selectedFabricType = null;
    selectedColor = null;
    selectedTexture = null;
    selectedTailorInfo = null;
  }

  // --------------------------------------------------
  // SUBMIT ORDER
  // --------------------------------------------------

  Future<void> submitOrder() async {
    if (isSubmitting) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (selectedFabric == null ||
        selectedFabricType == null ||
        selectedColor == null ||
        selectedTexture == null ||
        selectedTailorInfo == null) {
      _showMessage('Please complete all selections.');
      return;
    }

    if (estimatedDeliveryDateController.text.trim().isEmpty) {
      _showMessage('Please select an estimated delivery date.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please login before placing an order.');
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    final orderId = generateOrderId();

    try {
      final customerName =
          user.displayName?.split(' - ').first.trim() ?? 'No Name';

      await FirebaseFirestore.instance.collection(_ordersCollection).add({
        'orderId': orderId,
        'customerId': user.uid,
        'customerEmail': user.email ?? '',
        'customerName': customerName.isEmpty ? 'No Name' : customerName,
        'fabricName': selectedFabric!.name,
        'fabricPrice': selectedFabric!.discountedPrice,
        'selectedFabricType': selectedFabricType,
        'selectedColor': selectedColor,
        'selectedTexture': selectedTexture,
        'measurements': {
          'chest': chestController.text.trim(),
          'chestUnit': chestUnit,
          'waist': waistController.text.trim(),
          'waistUnit': waistUnit,
          'length': lengthController.text.trim(),
          'lengthUnit': lengthUnit,
          'arm': armController.text.trim(),
          'armUnit': armUnit,
        },
        'deliveryAddress': addressController.text.trim(),
        'phoneNumber': phoneController.text.trim(),
        'estimatedDeliveryDate': estimatedDeliveryDateController.text.trim(),
        'tailorId': selectedTailorInfo!.uid,
        'tailorName': selectedTailorInfo!.name,
        'tailorEmail': selectedTailorInfo!.email,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      if (!mounted) return;

      setState(() {
        resetForm();
        isSubmitting = false;
      });

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: _cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: _goldColor),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: _goldColor,
                  size: 58,
                ),
                const SizedBox(height: 18),
                const Text(
                  'ORDER PLACED!',
                  style: TextStyle(
                    color: _goldColor,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your order has been submitted successfully.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _ivoryColor, fontSize: 14),
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'YOUR ORDER ID',
                        style: TextStyle(
                          color: _goldColor,
                          fontSize: 11,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        orderId,
                        style: const TextStyle(
                          color: _ivoryColor,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _goldColor,
                      foregroundColor: _backgroundColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text(
                      'DONE',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      debugPrint('Order submission error: $e');

      if (mounted) {
        _showMessage('Unable to place your order. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // MESSAGE
  // --------------------------------------------------

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: _cardColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // --------------------------------------------------
  // SECTION HEADING
  // --------------------------------------------------

  Widget _sectionHeading(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _goldColor,
              fontSize: 21,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // FABRIC CARD
  // --------------------------------------------------

  Widget _fabricCard(Fabric fabric) {
    final isSelected = selectedFabric == fabric;

    return Container(
      decoration: BoxDecoration(
        color: _beigeCardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? _goldColor : Colors.white30,
          width: isSelected ? 3 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 3D MODEL AREA - BEIGE BACKGROUND
          SizedBox(
            height: 190,
            child: Stack(
              children: [
                Positioned.fill(
                  child:
                      fabric.modelPath != null
                          ? ModelViewer(
                            src: fabric.modelPath!,
                            alt: fabric.name,
                            ar: false,
                            autoRotate: true,
                            cameraControls: true,
                            backgroundColor: _beigeCardColor,
                          )
                          : const Center(
                            child: Icon(
                              Icons.checkroom,
                              color: _beigeDarkColor,
                              size: 65,
                            ),
                          ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _beigeDarkColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.view_in_ar, size: 14, color: _goldColor),
                        SizedBox(width: 5),
                        Text(
                          '3D MODEL',
                          style: TextStyle(
                            color: _ivoryColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // FABRIC DETAILS
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 13, 15, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fabric.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _beigeDarkColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Text(
                      'Rs ${fabric.discountedPrice}',
                      style: const TextStyle(
                        color: Color(0xFF72552C),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Rs ${fabric.price}',
                      style: const TextStyle(
                        color: _beigeMutedColor,
                        fontSize: 12,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                SizedBox(
                  height: 46,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        selectedFabric = fabric;
                        selectedFabricType = null;
                        selectedColor = null;
                        selectedTexture = null;
                      });
                    },
                    icon: Icon(
                      isSelected
                          ? Icons.check_circle
                          : Icons.shopping_bag_outlined,
                      size: 18,
                    ),
                    label: Text(
                      isSelected ? 'SELECTED' : 'CHOOSE THIS FABRIC',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.4,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isSelected
                              ? const Color(0xFF72552C)
                              : _beigeDarkColor,
                      foregroundColor: _ivoryColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 9),

                SizedBox(
                  height: 40,
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Preview3DScreen(fabric: fabric),
                        ),
                      );
                    },
                    icon: const Icon(Icons.threed_rotation, size: 17),
                    label: const Text(
                      'VIEW 3D MODEL',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _beigeDarkColor,
                      side: const BorderSide(color: _beigeDarkColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // RESPONSIVE FABRIC GRID
  // --------------------------------------------------

  Widget _fabricGrid(double width) {
    int columns;

    if (width < 600) {
      columns = 1;
    } else if (width < 950) {
      columns = 2;
    } else {
      columns = 3;
    }

    const spacing = 16.0;
    final cardWidth = (width - (spacing * (columns - 1))) / columns;

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children:
          fabrics.map((fabric) {
            return SizedBox(width: cardWidth, child: _fabricCard(fabric));
          }).toList(),
    );
  }

  // --------------------------------------------------
  // FORM FIELD DECORATION
  // --------------------------------------------------

  InputDecoration _inputDecoration(
    String label,
    IconData icon, {
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: _goldColor, size: 20),
      labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
      filled: true,
      fillColor: const Color(0xFF263244),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.white12),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _goldColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  // --------------------------------------------------
  // TEXT FORM FIELD
  // --------------------------------------------------

  Widget _textField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: _ivoryColor, fontSize: 14),
      decoration: _inputDecoration(label, icon, hint: hint),
      validator:
          validator ??
          (value) {
            if (value == null || value.trim().isEmpty) {
              return 'This field is required';
            }
            return null;
          },
    );
  }

  // --------------------------------------------------
  // DROPDOWN FIELD
  // --------------------------------------------------

  Widget _dropdownField({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      dropdownColor: _cardColor,
      style: const TextStyle(color: _ivoryColor, fontSize: 13),
      decoration: _inputDecoration(label, icon),
      iconEnabledColor: _goldColor,
      items:
          items.map((item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item, overflow: TextOverflow.ellipsis, maxLines: 1),
            );
          }).toList(),
      onChanged: onChanged,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select an option';
        }
        return null;
      },
    );
  }

  // --------------------------------------------------
  // MEASUREMENT FIELD
  // --------------------------------------------------

  Widget _measurementField({
    required String label,
    required TextEditingController controller,
    required String unit,
    required ValueChanged<String?> onUnitChanged,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: _textField(
            label: label,
            icon: Icons.straighten,
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Required';
              }

              final number = double.tryParse(value.trim());

              if (number == null || number <= 0) {
                return 'Enter valid value';
              }

              return null;
            },
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          flex: 2,
          child: DropdownButtonFormField<String>(
            value: unit,
            isExpanded: true,
            dropdownColor: _cardColor,
            style: const TextStyle(color: _ivoryColor, fontSize: 13),
            decoration: _inputDecoration('Unit', Icons.straighten),
            iconEnabledColor: _goldColor,
            items: const [
              DropdownMenuItem(value: 'in', child: Text('Inches')),
              DropdownMenuItem(value: 'cm', child: Text('CM')),
            ],
            onChanged: onUnitChanged,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // TAILOR DROPDOWN
  // --------------------------------------------------

  Widget _tailorDropdown() {
    if (isLoadingTailors) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF263244),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white12),
        ),
        child: const Row(
          children: [
            SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _goldColor,
              ),
            ),
            SizedBox(width: 12),
            Text('Loading tailors...', style: TextStyle(color: _ivoryColor)),
          ],
        ),
      );
    }

    if (tailorLoadingError) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF263244),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Unable to load tailors.',
                style: TextStyle(color: _ivoryColor),
              ),
            ),
            TextButton.icon(
              onPressed: fetchTailors,
              icon: const Icon(Icons.refresh, color: _goldColor),
              label: const Text('RETRY', style: TextStyle(color: _goldColor)),
            ),
          ],
        ),
      );
    }

    if (tailors.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF263244),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white12),
        ),
        child: const Column(
          children: [
            Icon(Icons.person_search, color: _goldColor, size: 32),
            SizedBox(height: 8),
            Text(
              'No Tailors Found',
              style: TextStyle(color: _ivoryColor, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 4),
            Text(
              'Please try again later.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return DropdownButtonFormField<TailorInfo>(
      value: selectedTailorInfo,
      isExpanded: true,
      dropdownColor: _cardColor,
      style: const TextStyle(color: _ivoryColor, fontSize: 13),
      decoration: _inputDecoration('Select Tailor', Icons.person_outline),
      iconEnabledColor: _goldColor,
      items:
          tailors.map((tailor) {
            return DropdownMenuItem<TailorInfo>(
              value: tailor,
              child: Text(tailor.name, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
      onChanged: (value) {
        setState(() {
          selectedTailorInfo = value;
        });
      },
      validator: (value) {
        if (value == null) {
          return 'Please select a tailor';
        }
        return null;
      },
    );
  }

  // --------------------------------------------------
  // ORDER FORM
  // --------------------------------------------------

  Widget _orderForm() {
    if (selectedFabric == null) {
      return const SizedBox.shrink();
    }

    final fabric = selectedFabric!;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _goldColor.withValues(alpha: 0.5)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeading(
              'CUSTOMIZE YOUR ORDER',
              'Enter your preferences and measurements.',
            ),

            // SELECTED FABRIC SUMMARY
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _beigeCardColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.checkroom, color: _beigeDarkColor, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fabric.name,
                          style: const TextStyle(
                            color: _beigeDarkColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rs ${fabric.discountedPrice}',
                          style: const TextStyle(
                            color: Color(0xFF72552C),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        selectedFabric = null;
                        selectedFabricType = null;
                        selectedColor = null;
                        selectedTexture = null;
                      });
                    },
                    child: const Text(
                      'CHANGE',
                      style: TextStyle(
                        color: Color(0xFF72552C),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'FABRIC PREFERENCES',
              style: TextStyle(
                color: _goldColor,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 13),

            _dropdownField(
              label: 'Fabric Type',
              icon: Icons.category_outlined,
              value: selectedFabricType,
              items: fabric.fabricTypes,
              onChanged: (value) {
                setState(() {
                  selectedFabricType = value;
                });
              },
            ),
            const SizedBox(height: 14),

            _dropdownField(
              label: 'Select Color',
              icon: Icons.palette_outlined,
              value: selectedColor,
              items: fabric.colors,
              onChanged: (value) {
                setState(() {
                  selectedColor = value;
                });
              },
            ),
            const SizedBox(height: 14),

            _dropdownField(
              label: 'Select Texture',
              icon: Icons.texture,
              value: selectedTexture,
              items: fabric.textures,
              onChanged: (value) {
                setState(() {
                  selectedTexture = value;
                });
              },
            ),

            const SizedBox(height: 25),

            const Text(
              'BODY MEASUREMENTS',
              style: TextStyle(
                color: _goldColor,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Enter your measurements carefully.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const SizedBox(height: 15),

            _measurementField(
              label: 'Chest',
              controller: chestController,
              unit: chestUnit,
              onUnitChanged: (value) {
                if (value != null) {
                  setState(() => chestUnit = value);
                }
              },
            ),
            const SizedBox(height: 13),

            _measurementField(
              label: 'Waist',
              controller: waistController,
              unit: waistUnit,
              onUnitChanged: (value) {
                if (value != null) {
                  setState(() => waistUnit = value);
                }
              },
            ),
            const SizedBox(height: 13),

            _measurementField(
              label: 'Length',
              controller: lengthController,
              unit: lengthUnit,
              onUnitChanged: (value) {
                if (value != null) {
                  setState(() => lengthUnit = value);
                }
              },
            ),
            const SizedBox(height: 13),

            _measurementField(
              label: 'Arm',
              controller: armController,
              unit: armUnit,
              onUnitChanged: (value) {
                if (value != null) {
                  setState(() => armUnit = value);
                }
              },
            ),

            const SizedBox(height: 25),

            const Text(
              'DELIVERY INFORMATION',
              style: TextStyle(
                color: _goldColor,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 15),

            _textField(
              label: 'Delivery Address',
              icon: Icons.location_on_outlined,
              controller: addressController,
              hint: 'Enter your complete address',
              validator: (value) {
                if (value == null || value.trim().length < 5) {
                  return 'Please enter a valid address';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            _textField(
              label: 'Phone Number',
              icon: Icons.phone_outlined,
              controller: phoneController,
              hint: 'Enter your contact number',
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value == null || value.trim().length < 7) {
                  return 'Please enter a valid phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: estimatedDeliveryDateController,
              readOnly: true,
              style: const TextStyle(color: _ivoryColor, fontSize: 14),
              onTap: _selectDate,
              decoration: _inputDecoration(
                'Estimated Delivery Date',
                Icons.calendar_month_outlined,
                hint: 'Choose delivery date',
              ).copyWith(
                suffixIcon: IconButton(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.date_range, color: _goldColor),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please select a delivery date';
                }
                return null;
              },
            ),

            const SizedBox(height: 25),

            const Text(
              'CHOOSE YOUR TAILOR',
              style: TextStyle(
                color: _goldColor,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 13),

            _tailorDropdown(),

            const SizedBox(height: 27),

            // SUBMIT BUTTON
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: isSubmitting ? null : submitOrder,
                icon:
                    isSubmitting
                        ? const SizedBox(
                          height: 19,
                          width: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _backgroundColor,
                          ),
                        )
                        : const Icon(Icons.shopping_bag_outlined),
                label: Text(
                  isSubmitting ? 'PLEASE WAIT...' : 'SUBMIT ORDER',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _goldColor,
                  foregroundColor: _backgroundColor,
                  disabledBackgroundColor: _goldColor.withValues(alpha: 0.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 2,
                ),
              ),
            ),

            const SizedBox(height: 10),

            const Center(
              child: Text(
                'Please review your details before submitting.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: _goldColor),
        title: const Text(
          'FABRIC COLLECTION',
          style: TextStyle(
            color: _goldColor,
            fontWeight: FontWeight.bold,
            fontSize: 17,
            letterSpacing: 1.1,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 5),

                      const Text(
                        'Discover Your Style',
                        style: TextStyle(
                          color: _ivoryColor,
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 7),

                      const Text(
                        'Explore our collection and customize your outfit.',
                        style: TextStyle(color: Colors.white60, fontSize: 13),
                      ),

                      const SizedBox(height: 25),

                      if (selectedFabric == null) ...[
                        _sectionHeading(
                          'OUR COLLECTION',
                          'Choose a fabric to customize your outfit.',
                        ),
                        _fabricGrid(constraints.maxWidth),
                      ] else ...[
                        _orderForm(),
                      ],

                      const SizedBox(height: 35),

                      Center(
                        child: Text(
                          'PREMIUM TAILORING EXPERIENCE',
                          style: TextStyle(
                            color: _goldColor.withValues(alpha: 0.7),
                            fontSize: 10,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// --------------------------------------------------
// FULL SCREEN 3D PREVIEW
// --------------------------------------------------

class Preview3DScreen extends StatelessWidget {
  final Fabric fabric;

  const Preview3DScreen({super.key, required this.fabric});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _beigeCardColor,
      appBar: AppBar(
        backgroundColor: _beigeCardColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: _beigeDarkColor),
        title: Text(
          fabric.name,
          style: const TextStyle(
            color: _beigeDarkColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child:
                  fabric.modelPath != null
                      ? ModelViewer(
                        src: fabric.modelPath!,
                        alt: fabric.name,
                        ar: false,
                        autoRotate: true,
                        cameraControls: true,
                        backgroundColor: _beigeCardColor,
                      )
                      : const Center(
                        child: Icon(
                          Icons.checkroom,
                          color: _beigeDarkColor,
                          size: 80,
                        ),
                      ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text(
                    'BACK TO COLLECTION',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.7,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _beigeDarkColor,
                    foregroundColor: _ivoryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
