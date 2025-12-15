import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class EditProductScreen extends StatefulWidget {
  final String productId;
  final Map<String, dynamic> product;

  const EditProductScreen({
    super.key,
    required this.productId,
    required this.product,
  });

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController nameController;
  late TextEditingController priceController;
  late TextEditingController descriptionController;
  final TextEditingController _urlController = TextEditingController();

  final ImagePicker picker = ImagePicker();

  List<String> existingImages = [];
  List<XFile> newImages = [];
  List<String> newWebImages = [];

  // 🆕 Category Variables
  final List<String> _categories = [
    "All",
    "Mobiles",
    "Laptops",
    "Watches",
    "Headphones",
    "Accessories",
  ];
  String? _selectedCategory; // Stores the selected category

  bool isSaving = false;

  // 🔴 REPLACE WITH YOUR ACTUAL KEYS
  final String cloudName = "dybfo9itn";
  final String uploadPreset = "ml_default";

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(text: widget.product['name'] ?? '');
    priceController = TextEditingController(
      text: widget.product['price'].toString(),
    );
    descriptionController = TextEditingController(
      text: widget.product['description'] ?? '',
    );

    // 🆕 Initialize Category from existing product data
    String? dbCategory = widget.product['category'];
    // Only set if the value exists in our list (prevents errors if categories change later)
    if (dbCategory != null && _categories.contains(dbCategory)) {
      _selectedCategory = dbCategory;
    }

    // Load existing images
    if (widget.product['images'] != null &&
        (widget.product['images'] as List).isNotEmpty) {
      existingImages = List<String>.from(widget.product['images']);
    } else if (widget.product['image'] != null &&
        widget.product['image'] != "") {
      existingImages = [widget.product['image']];
    }
  }

  Future<void> pickImages() async {
    final picked = await picker.pickMultiImage();
    if (picked.isNotEmpty) {
      setState(() {
        newImages.addAll(picked);
      });
    }
  }

  void _addUrlImage() {
    if (_urlController.text.isNotEmpty) {
      setState(() {
        newWebImages.add(_urlController.text.trim());
        _urlController.clear();
      });
    }
  }

  Future<List<String>> uploadImagesToCloudinary() async {
    List<String> uploadedUrls = [];

    for (var image in newImages) {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload'),
      );

      request.fields['upload_preset'] = uploadPreset;
      request.files.add(await http.MultipartFile.fromPath('file', image.path));

      try {
        final response = await request.send();
        final resStr = await response.stream.bytesToString();
        final resData = jsonDecode(resStr);

        if (response.statusCode == 200) {
          uploadedUrls.add(resData['secure_url']);
        }
      } catch (e) {
        print("Upload Error: $e");
      }
    }
    return uploadedUrls;
  }

  Future<void> saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    // 🆕 Validation: Ensure Category is selected
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select a category"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      // 1. Combine Images
      List<String> finalImages = [...existingImages, ...newWebImages];

      // 2. Upload New Local Images
      if (newImages.isNotEmpty) {
        final uploadedUrls = await uploadImagesToCloudinary();
        finalImages.addAll(uploadedUrls);
      }

      // 3. Update Firestore
      await FirebaseFirestore.instance
          .collection('products')
          .doc(widget.productId)
          .update({
            'name': nameController.text.trim(),
            'price':
                double.tryParse(
                  priceController.text.replaceAll(',', '').trim(),
                ) ??
                0.0,
            'description': descriptionController.text.trim(),
            'category': _selectedCategory, // 🆕 Update Category
            'images': finalImages,
            'image': finalImages.isNotEmpty ? finalImages.first : '',
          });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Product updated successfully"),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
      );
    }

    setState(() => isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Product")),
      body: isSaving
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 🔹 NAME
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: "Product Name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v!.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 15),

                    // 🆕 CATEGORY DROPDOWN
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: "Category",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: _categories.map((String category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _selectedCategory = newValue;
                        });
                      },
                      validator: (value) =>
                          value == null ? "Please select a category" : null,
                    ),

                    const SizedBox(height: 15),

                    // 🔹 PRICE
                    TextFormField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Price",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v!.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 15),

                    // 🔹 DESCRIPTION
                    TextFormField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: "Description",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 🔹 IMAGES SECTION
                    const Text(
                      "Product Images",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // URL INPUT
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _urlController,
                            decoration: InputDecoration(
                              hintText: "Paste image URL...",
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _addUrlImage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueGrey,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text("Add URL"),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        // 1. EXISTING
                        ...existingImages.map((url) {
                          return _buildImageThumbnail(
                            imageProvider: NetworkImage(url),
                            onDelete: () {
                              setState(() => existingImages.remove(url));
                            },
                          );
                        }),
                        // 2. NEW WEB
                        ...newWebImages.map((url) {
                          return _buildImageThumbnail(
                            imageProvider: NetworkImage(url),
                            isWeb: true,
                            onDelete: () {
                              setState(() => newWebImages.remove(url));
                            },
                          );
                        }),
                        // 3. NEW LOCAL
                        ...newImages.map((file) {
                          return _buildImageThumbnail(
                            imageProvider: FileImage(File(file.path)),
                            isNew: true,
                            onDelete: () {
                              setState(() => newImages.remove(file));
                            },
                          );
                        }),
                        // 4. ADD BUTTON
                        GestureDetector(
                          onTap: pickImages,
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate,
                                  color: Colors.grey,
                                ),
                                Text(
                                  "Gallery",
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    // 🔹 SAVE BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: saveProduct,
                        child: const Text(
                          "Save Changes",
                          style: TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildImageThumbnail({
    required ImageProvider imageProvider,
    required VoidCallback onDelete,
    bool isNew = false,
    bool isWeb = false,
  }) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image(
            image: imageProvider,
            width: 80,
            height: 80,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 80,
              height: 80,
              color: Colors.grey[300],
              child: const Icon(Icons.broken_image, color: Colors.grey),
            ),
          ),
        ),
        if (isNew)
          Positioned(
            bottom: 0,
            left: 0,
            child: _buildBadge(Colors.blue, "New"),
          ),
        if (isWeb)
          Positioned(
            bottom: 0,
            left: 0,
            child: _buildBadge(Colors.purple, "Link"),
          ),
        Positioned(
          right: 0,
          top: 0,
          child: GestureDetector(
            onTap: onDelete,
            child: const CircleAvatar(
              radius: 10,
              backgroundColor: Colors.red,
              child: Icon(Icons.close, size: 12, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBadge(Color color, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 8),
      ),
    );
  }
}
