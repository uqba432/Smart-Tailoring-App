import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'dart:math';

// Data class for Fabric - UPDATED with modelPath
class Fabric {
  final String name;
  final int price;
  final List<String> fabricTypes; // Style-based types
  final List<String> colors;
  final List<String> textures;
  final String? modelPath; // Added: Path to the 3D model

  Fabric({
    required this.name,
    required this.price,
    required this.fabricTypes,
    required this.colors,
    required this.textures,
    this.modelPath, // Added to constructor
  });

  int get discountedPrice => (price * 0.8).round();
}

// Data class to hold Tailor's information (UID, Name, and Email)
class TailorInfo {
  final String
  uid; // This should be the Firebase Authentication UID of the tailor
  final String name; // Display name of the tailor
  final String email; // Add tailor's email

  TailorInfo({required this.uid, required this.name, required this.email});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TailorInfo &&
          runtimeType == other.runtimeType &&
          uid == other.uid;

  @override
  int get hashCode => uid.hashCode;

  @override
  String toString() {
    return 'TailorInfo(uid: $uid, name: $name, email: $email)';
  }
}

class FabricsScreen extends StatefulWidget {
  const FabricsScreen({super.key});

  @override
  _FabricsScreenState createState() => _FabricsScreenState();
}

class _FabricsScreenState extends State<FabricsScreen> {
  static const String _tailorsCollection = 'tailors';
  static const String _ordersCollection = 'orders';
  static const String _tailorNameField = 'name';
  static const String _tailorUidField = 'uid';
  static const String _tailorEmailField = 'email'; // New field for tailor email

  int? selectedFabricIndex;
  TailorInfo? selectedTailorInfo;
  bool isPreviewing = false; // Not directly used here, but kept for context
  bool isSubmitting = false;

  List<TailorInfo> tailorList = [];

  String? selectedFabricType;
  String? selectedColor;
  String? selectedTexture;

  // UPDATED: fabrics list with modelPath for each item
  final List<Fabric> fabrics = [
    Fabric(
      name: 'MEN COAT',
      price: 5800,
      fabricTypes: ['Classic Formal', 'Vintage Style', 'Business Attire'],
      colors: ['Charcoal Grey', 'Navy Blue', 'Camel Brown'],
      textures: ['Plain Fabric', 'Arrow Design', 'Box Design'],
      modelPath: 'assets/models/coat.glb',
    ),
    Fabric(
      name: 'FORMAL SHIRT',
      price: 1800,
      fabricTypes: ['Office Standard', 'Smart Casual', 'Evening Wear'],
      colors: ['Sky Blue', 'White', 'Light Pink'],
      textures: ['Solid', 'Fine lining', 'Oxford Cloth'],
      modelPath: 'assets/models/shirt.glb',
    ),
    Fabric(
      name: 'KURTA',
      price: 2000,
      fabricTypes: ['Pakistani Style', 'Casual', 'Festive Wear'],
      colors: ['Black', 'Maroon', 'Off-White'],
      textures: ['Plain', 'Printed', 'Chikan'],
      modelPath: 'assets/models/kurta2.glb',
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
      modelPath: 'assets/models/ladies2.glb',
    ),
  ];

  final TextEditingController chestController = TextEditingController();
  final TextEditingController waistController = TextEditingController();
  final TextEditingController lengthController = TextEditingController();
  final TextEditingController armController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  // NEW: Controller for estimated delivery date
  final TextEditingController estimatedDeliveryDateController =
      TextEditingController();

  String chestUnit = 'in';
  String waistUnit = 'in';
  String lengthUnit = 'in';
  String armUnit = 'in';

  final List<String> units = ['in', 'cm'];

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
    estimatedDeliveryDateController.dispose(); // Dispose the new controller
    super.dispose();
  }

  void resetFabricSelections() {
    setState(() {
      selectedFabricType = null;
      selectedColor = null;
      selectedTexture = null;
    });
  }

  Future<void> fetchTailors() async {
    try {
      QuerySnapshot snapshot =
          await FirebaseFirestore.instance.collection(_tailorsCollection).get();

      final List<TailorInfo> fetchedTailors =
          snapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>?;
            String tailorName =
                data?[_tailorNameField] as String? ?? 'Unnamed Tailor';
            String tailorUid = data?[_tailorUidField] as String? ?? doc.id;
            String tailorEmail =
                data?[_tailorEmailField] as String? ??
                'No Email'; // Fetch tailor email

            if (data == null || data[_tailorUidField] == null) {
              print(
                "Warning: Tailor document ${doc.id} is missing '$_tailorUidField' field. Using document ID as UID.",
              );
            }
            if (data == null || data[_tailorNameField] == null) {
              print(
                "Warning: Tailor document ${doc.id} is missing '$_tailorNameField' field. Using default name.",
              );
            }
            if (data == null || data[_tailorEmailField] == null) {
              print(
                "Warning: Tailor document ${doc.id} is missing '$_tailorEmailField' field. Using default email.",
              );
            }
            return TailorInfo(
              uid: tailorUid,
              name: tailorName,
              email: tailorEmail,
            ); // Pass email to TailorInfo
          }).toList();

      if (mounted) {
        setState(() {
          tailorList = fetchedTailors;
        });
      }
    } catch (e) {
      print('Error fetching tailors: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load tailors. Please try again.')),
        );
      }
    }
  }

  String generateOrderId() {
    // Generate a random 4-digit number (from 1000 to 9999)
    final String randomId = (Random().nextInt(9000) + 1000).toString();
    return 'ORD$randomId';
  }

  // NEW: Function to pick date
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(
        Duration(days: 7),
      ), // Default to 7 days from now
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)), // 1 year from now
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.cyan.shade700, // Header background color
              onPrimary: Colors.white, // Header text color
              onSurface: Colors.black87, // Body text color
            ),
            dialogTheme: DialogThemeData(backgroundColor: Colors.white),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        estimatedDeliveryDateController.text =
            "${picked.day}/${picked.month}/${picked.year}";
      });
    }
  }

  Future<void> submitOrder() async {
    final String chest = chestController.text.trim();
    final String waist = waistController.text.trim();
    final String length = lengthController.text.trim();
    final String arm = armController.text.trim();
    final String address = addressController.text.trim();
    final String phone = phoneController.text.trim();
    // NEW: Get estimated delivery date
    final String estimatedDeliveryDate =
        estimatedDeliveryDateController.text.trim();

    if (selectedTailorInfo == null ||
        selectedFabricIndex == null ||
        selectedFabricType == null ||
        selectedColor == null ||
        selectedTexture == null ||
        chest.isEmpty ||
        waist.isEmpty ||
        length.isEmpty ||
        arm.isEmpty ||
        address.isEmpty ||
        phone.isEmpty ||
        estimatedDeliveryDate.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.cyan.shade200,
          content: Text(
            'Please fill all details, select fabric, tailor, type, color, texture, and estimated delivery date.', // UPDATED message
            style: TextStyle(color: Colors.black87),
          ),
        ),
      );
      return;
    }

    if (phone.length < 7) {
      // Basic phone number validation
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.cyan,
          content: Text(
            'Invalid phone number. Please enter a valid phone number.',
            style: TextStyle(color: Colors.black87),
          ),
        ),
      );
      return;
    }

    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade300,
          content: Text('You must be logged in to place an order'),
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    final Fabric fabric = fabrics[selectedFabricIndex!];
    final String orderId = generateOrderId();

    try {
      await FirebaseFirestore.instance.collection(_ordersCollection).add({
        'orderId': orderId,
        'customerId': user.uid,
        'customerEmail': user.email,
        'customerName': (user.displayName?.split(' - ').first ?? 'No Name'),
        'fabricName': fabric.name,
        'fabricPrice': fabric.discountedPrice, // Use discounted price
        'selectedFabricType': selectedFabricType,
        'selectedColor': selectedColor,
        'selectedTexture': selectedTexture,
        'measurements': {
          'chest': chest,
          'chestUnit': chestUnit,
          'waist': waist,
          'waistUnit': waistUnit,
          'length': length,
          'lengthUnit': lengthUnit,
          'arm': arm,
          'armUnit': armUnit,
        },
        'deliveryAddress': address,
        'phoneNumber': phone,
        'estimatedDeliveryDate': estimatedDeliveryDate, //Add to Firestore
        'tailorId': selectedTailorInfo!.uid,
        'tailorName': selectedTailorInfo!.name,
        'tailorEmail': selectedTailorInfo!.email, // Store tailor's email
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      if (mounted) {
        showDialog(
          context: context,
          builder:
              (_) => AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                title: Text(
                  'Order Submitted!',
                  style: TextStyle(
                    color: Colors.cyan.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: Text(
                  'Your order has been submitted successfully.\nOrder ID: $orderId',
                  style: TextStyle(fontSize: 16),
                ),
                actions: [
                  TextButton(
                    child: Text("OK", style: TextStyle(color: Colors.cyan)),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
        );
      }

      setState(() {
        selectedFabricIndex = null;
        selectedTailorInfo = null;
        resetFabricSelections();
        chestController.clear();
        waistController.clear();
        lengthController.clear();
        armController.clear();
        addressController.clear();
        phoneController.clear();
        estimatedDeliveryDateController.clear(); // Clear the new controller
      });
    } catch (e) {
      print('Error submitting order: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade300,
            content: Text('Failed to submit order. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  // show3DPreview function remains the same, but now it will receive a Fabric with modelPath
  void show3DPreview(Fabric fabric) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => Preview3DScreen(
              fabric: fabric,
              onClose: () {
                // When preview is closed, pop the screen
                Navigator.pop(context);
              },
            ),
      ),
    );
  }

  // buildFabricBox is UPDATED to display the ModelViewer and discounted price
  Widget buildFabricBox(int index) {
    final fabric = fabrics[index];
    final originalPrice = fabric.price;
    final discountedPrice = fabric.discountedPrice;
    return GestureDetector(
      onTap: () {
        setState(() {
          if (selectedFabricIndex != index) {
            resetFabricSelections();
          }
          selectedFabricIndex = index;
        });
      },
      child: Container(
        constraints: BoxConstraints(minHeight: 320),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color:
                selectedFabricIndex == index
                    ? Colors.cyan
                    : Colors.grey.shade300,
            width:
                selectedFabricIndex == index
                    ? 2.0
                    : 1.0, // Thicker border when selected
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // This is the key change: Using ModelViewer for display
            // Wrapped in GestureDetector to allow tapping for full preview
            GestureDetector(
              // Wrap ModelViewer with GestureDetector to enable tap
              onTap: () => show3DPreview(fabric), // Call show3DPreview on tap
              child: Container(
                height: 190,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200], // Background for the viewer area
                  borderRadius: BorderRadius.circular(12),
                ),
                child:
                    fabric.modelPath != null && fabric.modelPath!.isNotEmpty
                        ? ModelViewer(
                          src: fabric.modelPath!, // Your GLB model path
                          alt: "A 3D model of ${fabric.name}",
                          ar: true, // Enable AR mode if supported
                          autoPlay: true, // Model rotates automatically
                          cameraControls: true, // Allow user to control camera
                          backgroundColor:
                              Colors.transparent, // Background of the 3D scene
                        )
                        : Center(
                          child: Text(
                            '3D Model Not Available\n(Tap for Info)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                            ),
                          ),
                        ),
              ),
            ),
            SizedBox(height: 12),
            Text(
              fabric.name,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Rs. $discountedPrice',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: Colors.cyan.shade700,
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'Rs. $originalPrice',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildMeasurementField(
    String label,
    TextEditingController controller,
    String selectedUnit,
    Function(String?) onUnitChanged,
  ) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: label,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.cyan),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            keyboardType: TextInputType.number,
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          flex: 1,
          child: DropdownButtonFormField<String>(
            value: selectedUnit,
            items:
                units
                    .map(
                      (unit) =>
                          DropdownMenuItem(value: unit, child: Text(unit)),
                    )
                    .toList(),
            onChanged: onUnitChanged,
            decoration: InputDecoration(
              labelText: 'Unit',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.cyan),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStyledDropdown<T>({
    required String hintText,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String? Function(T?)? validator,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      hint: Text(hintText),
      isExpanded: true,
      items: items,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: hintText,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.cyan),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedFabric =
        selectedFabricIndex != null ? fabrics[selectedFabricIndex!] : null;

    // NEW: card ki chaudai. Mobile pe poori width (pehle jaisa),
    // web / bari screen pe max 340 taake fabric bade bade na dikhein.
    final double cardWidth = min(340.0, MediaQuery.of(context).size.width - 32);

    return Scaffold(
      appBar: AppBar(
        title: Text('Place Order'),
        backgroundColor: Colors.cyan.shade600,
        actions: [
          if (selectedFabric != null)
            TextButton(
              onPressed: () {
                setState(() {
                  selectedFabricIndex = null;
                  selectedTailorInfo = null;
                  resetFabricSelections();
                  chestController.clear();
                  waistController.clear();
                  lengthController.clear();
                  armController.clear();
                  addressController.clear();
                  phoneController.clear();
                  estimatedDeliveryDateController.clear();
                });
              },
              child: Text(
                'Change Fabric',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        // NEW: content ko beech mein rakhein aur max chaudai limit karein
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: selectedFabric == null ? 1200 : 600,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (selectedFabric == null) ...[
                  Text(
                    "Select a Fabric",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.cyan.shade800,
                    ),
                  ),
                  SizedBox(height: 16),
                  // CHANGED: Column ki jagah Wrap. Bari screen pe fabrics
                  // ek row mein kai kai, mobile pe ek ke neeche ek.
                  Wrap(
                    spacing: 24,
                    runSpacing: 24,
                    alignment: WrapAlignment.start,
                    children:
                        fabrics.asMap().entries.map((entry) {
                          final index = entry.key;
                          return SizedBox(
                            width: cardWidth,
                            child: buildFabricBox(index),
                          );
                        }).toList(),
                  ),
                ] else ...[
                  // CHANGED: selected fabric card bhi beech mein, chhoti chaudai ke saath
                  Center(
                    child: SizedBox(
                      width: cardWidth,
                      child: buildFabricBox(
                        selectedFabricIndex!,
                      ), // Display the selected fabric box
                    ),
                  ),
                  SizedBox(height: 20),

                  _buildStyledDropdown<String>(
                    hintText: "Select Style/Type", // Updated hint
                    value: selectedFabricType,
                    items:
                        selectedFabric.fabricTypes.map((type) {
                          return DropdownMenuItem<String>(
                            value: type,
                            child: Text(type),
                          );
                        }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedFabricType = newValue;
                      });
                    },
                    validator:
                        (value) =>
                            value == null ? 'Please select a style/type' : null,
                  ),
                  SizedBox(height: 12),

                  _buildStyledDropdown<String>(
                    hintText: "Select Color",
                    value: selectedColor,
                    items:
                        selectedFabric.colors.map((color) {
                          return DropdownMenuItem<String>(
                            value: color,
                            child: Text(color),
                          );
                        }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedColor = newValue;
                      });
                    },
                    validator:
                        (value) =>
                            value == null ? 'Please select a color' : null,
                  ),
                  SizedBox(height: 12),

                  _buildStyledDropdown<String>(
                    hintText: "Select Texture",
                    value: selectedTexture,
                    items:
                        selectedFabric.textures.map((texture) {
                          return DropdownMenuItem<String>(
                            value: texture,
                            child: Text(texture),
                          );
                        }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedTexture = newValue;
                      });
                    },
                    validator:
                        (value) =>
                            value == null ? 'Please select a texture' : null,
                  ),
                  SizedBox(height: 20),

                  tailorList.isEmpty
                      ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Center(
                          child: Text(
                            'Loading tailors...',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ),
                      )
                      : _buildStyledDropdown<TailorInfo>(
                        hintText: "Select Tailor",
                        value: selectedTailorInfo,
                        items:
                            tailorList.map((tailor) {
                              return DropdownMenuItem<TailorInfo>(
                                value: tailor,
                                child: Text(tailor.name),
                              );
                            }).toList(),
                        onChanged: (TailorInfo? newValue) {
                          setState(() {
                            selectedTailorInfo = newValue;
                          });
                        },
                        validator:
                            (value) =>
                                value == null ? 'Please select a tailor' : null,
                      ),
                  SizedBox(height: 12),
                  buildMeasurementField(
                    "Chest",
                    chestController,
                    chestUnit,
                    (v) => setState(() => chestUnit = v!),
                  ),
                  SizedBox(height: 12),
                  buildMeasurementField(
                    "Waist",
                    waistController,
                    waistUnit,
                    (v) => setState(() => waistUnit = v!),
                  ),
                  SizedBox(height: 12),
                  buildMeasurementField(
                    "Length",
                    lengthController,
                    lengthUnit,
                    (v) => setState(() => lengthUnit = v!),
                  ),
                  SizedBox(height: 12),
                  buildMeasurementField(
                    "Arm",
                    armController,
                    armUnit,
                    (v) => setState(() => armUnit = v!),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: addressController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Delivery Address',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.cyan),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  // NEW: Estimated Delivery Date TextField
                  GestureDetector(
                    onTap: () => _selectDate(context),
                    child: AbsorbPointer(
                      child: TextField(
                        controller: estimatedDeliveryDateController,
                        decoration: InputDecoration(
                          labelText: 'Estimated Delivery Date',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.cyan),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          suffixIcon: Icon(
                            Icons.calendar_today,
                            color: Colors.cyan,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.cyan),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: isSubmitting ? null : submitOrder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyan.shade700,
                      padding: EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: Size(double.infinity, 50),
                    ),
                    child:
                        isSubmitting
                            ? SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                            : Text(
                              'Submit Order',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Preview3DScreen - UPDATED to use ModelViewer
class Preview3DScreen extends StatelessWidget {
  final Fabric fabric;
  final VoidCallback onClose;

  const Preview3DScreen({
    super.key,
    required this.fabric,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('3D Preview: ${fabric.name}'),
        backgroundColor: Colors.cyan.shade600,
        leading: IconButton(icon: Icon(Icons.close), onPressed: onClose),
      ),
      body:
          fabric.modelPath != null && fabric.modelPath!.isNotEmpty
              ? ModelViewer(
                src: fabric.modelPath!, // Load the 3D model
                alt: "A 3D model of ${fabric.name}",
                ar: true, // Enable Augmented Reality
                autoPlay: true, // Auto-rotate model
                cameraControls: true, // Allow user to control camera
                backgroundColor: Colors.white, // Background of the 3D view
              )
              : Center(
                child: Text(
                  'No 3D model available for ${fabric.name}.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, color: Colors.grey),
                ),
              ),
    );
  }
}
