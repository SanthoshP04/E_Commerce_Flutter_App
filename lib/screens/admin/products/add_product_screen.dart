import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();

  // Categories
  final List<String> _categories = [
    "Mobiles",
    "Laptops",
    "Watches",
    "Headphones",
    "Accessories",
  ];
  String? _selectedCategory;

  List<File> _selectedImages = [];
  List<String> _webImages = [];
  bool _isLoading = false;

  // ================= PICK IMAGES =================
  Future<void> _pickImages() async {
    final List<XFile> pickedFiles = await ImagePicker().pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(pickedFiles.map((file) => File(file.path)));
      });
    }
  }

  void _addUrlImage() {
    if (_urlController.text.isNotEmpty) {
      setState(() {
        _webImages.add(_urlController.text.trim());
        _urlController.clear();
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      if (index < _selectedImages.length) {
        _selectedImages.removeAt(index);
      } else {
        _webImages.removeAt(index - _selectedImages.length);
      }
    });
  }

  // ================= CLOUDINARY UPLOAD =================
  Future<String?> _uploadToCloudinary(File file) async {
    const String cloudName = "dybfo9itn";
    const String uploadPreset = "ml_default";

    final uri = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    );

    final request = http.MultipartRequest("POST", uri)
      ..fields["upload_preset"] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath("file", file.path));

    try {
      final response = await request.send();
      final res = await http.Response.fromStream(response);

      if (response.statusCode == 200) {
        return jsonDecode(res.body)["secure_url"];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ================= ADD PRODUCT =================
  Future<void> _addProduct() async {
    if (_nameController.text.isEmpty ||
        _priceController.text.isEmpty ||
        _selectedCategory == null ||
        (_selectedImages.isEmpty && _webImages.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Please fill all fields, select a category & add an image",
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      List<String> finalImageUrls = [];
      finalImageUrls.addAll(_webImages);

      for (var file in _selectedImages) {
        final url = await _uploadToCloudinary(file);
        if (url != null) {
          finalImageUrls.add(url);
        }
      }

      if (finalImageUrls.isEmpty) {
        throw "Image upload failed";
      }

      await FirebaseFirestore.instance.collection("products").add({
        "name": _nameController.text.trim(),
        "price":
            double.tryParse(_priceController.text.replaceAll(',', '')) ?? 0.0,
        "description": _descController.text.trim(),
        "category": _selectedCategory,
        "images": finalImageUrls,
        "image": finalImageUrls.first,
        "createdAt": FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Product Added Successfully"),
          backgroundColor: Colors.green,
        ),
      );

      _resetForm();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _nameController.clear();
    _priceController.clear();
    _descController.clear();
    _urlController.clear();
    setState(() {
      _selectedImages = [];
      _webImages = [];
      _selectedCategory = null;
    });
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    final totalImages = _selectedImages.length + _webImages.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: const Text("Add New Product"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // IMAGE HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Product Images",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: _pickImages,
                  icon: const Icon(Icons.photo_library),
                  label: const Text("Pick from Gallery"),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.indigo,
                    backgroundColor: Colors.indigo.withOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // IMAGE LIST
            totalImages == 0
                ? Container(
                    height: 120,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(child: Text("No images selected")),
                  )
                : SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: totalImages,
                      itemBuilder: (context, index) {
                        final isLocal = index < _selectedImages.length;
                        final imageProvider = isLocal
                            ? FileImage(_selectedImages[index])
                            : NetworkImage(
                                    _webImages[index - _selectedImages.length],
                                  )
                                  as ImageProvider;

                        return Stack(
                          children: [
                            Container(
                              width: 100,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                image: DecorationImage(
                                  image: imageProvider,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              right: 8,
                              top: 4,
                              child: GestureDetector(
                                onTap: () => _removeImage(index),
                                child: const CircleAvatar(
                                  radius: 10,
                                  backgroundColor: Colors.red,
                                  child: Icon(
                                    Icons.close,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

            const SizedBox(height: 20),

            // URL INPUT
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    decoration: InputDecoration(
                      hintText: "Paste image URL",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _addUrlImage,
                  child: const Text("Add"),
                ),
              ],
            ),

            const SizedBox(height: 25),

            // FORM
            _buildField(_nameController, "Product Name", Icons.shopping_bag),
            const SizedBox(height: 15),

            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: "Category",
                prefixIcon: Icon(Icons.category),
              ),
              items: _categories
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
              },
            ),

            const SizedBox(height: 15),
            _buildField(
              _priceController,
              "Price",
              Icons.currency_rupee,
              keyboard: TextInputType.number,
            ),
            const SizedBox(height: 15),
            _buildField(
              _descController,
              "Description",
              Icons.description,
              maxLines: 3,
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _addProduct,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("ADD PRODUCT"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
