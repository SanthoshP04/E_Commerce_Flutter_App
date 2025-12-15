import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

class BannerAdminScreen extends StatefulWidget {
  const BannerAdminScreen({super.key});

  @override
  State<BannerAdminScreen> createState() => _BannerAdminScreenState();
}

class _BannerAdminScreenState extends State<BannerAdminScreen> {
  File? _selectedImage;
  String? _previewUrl; // Cloudinary URL
  bool _isUploading = false;

  final TextEditingController _urlController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  // ☁️ Cloudinary Config
  final String cloudName = "dybfo9itn";
  final String uploadPreset = "ml_default";

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  // 🖼 Pick Image from Gallery
  Future<void> _pickImage() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);

    if (picked != null && mounted) {
      setState(() {
        _selectedImage = File(picked.path);
        _previewUrl = null;
        _urlController.clear();
      });
    }
  }

  // ☁️ Upload LOCAL image to Cloudinary
  Future<String?> _uploadFileToCloudinary(File image) async {
    final uri = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    );

    final request = http.MultipartRequest("POST", uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', image.path));

    final response = await request.send();
    final res = await http.Response.fromStream(response);

    if (response.statusCode == 200) {
      return jsonDecode(res.body)['secure_url'];
    }
    return null;
  }

  // 🌐 Upload IMAGE URL to Cloudinary (HOTLINK SAFE)
  // FIXED: Changed to http.post for better reliability with URL strings
  Future<String?> _uploadUrlToCloudinary(String imageUrl) async {
    final uri = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    );

    try {
      final response = await http.post(
        uri,
        body: {
          'upload_preset': uploadPreset,
          'file': imageUrl, // Cloudinary fetches this URL
        },
      );

      if (response.statusCode == 200) {
        final secureUrl = jsonDecode(response.body)['secure_url'];
        return secureUrl;
      } else {
        debugPrint("Cloudinary Error: ${response.body}");
        return null;
      }
    } catch (e) {
      debugPrint("Error uploading URL: $e");
      return null;
    }
  }

  // 💾 Save Banner (Creates Firestore Collection Automatically)
  Future<void> _saveBanner() async {
    // Check if nothing is selected AND text field is empty
    if (_selectedImage == null &&
        _previewUrl == null &&
        _urlController.text.isEmpty) {
      return;
    }

    setState(() => _isUploading = true);

    try {
      String? finalImageUrl;

      // 1. If Local File Selected -> Upload it
      if (_selectedImage != null) {
        finalImageUrl = await _uploadFileToCloudinary(_selectedImage!);
      }
      // 2. If URL Text is present but not uploaded yet -> Upload it now
      else if (_urlController.text.isNotEmpty && _previewUrl == null) {
        finalImageUrl = await _uploadUrlToCloudinary(
          _urlController.text.trim(),
        );
      }
      // 3. If URL was already uploaded and previewed
      else {
        finalImageUrl = _previewUrl;
      }

      if (finalImageUrl == null) throw "Upload failed or Invalid URL";

      // Save to Firestore
      await FirebaseFirestore.instance.collection('banners').add({
        'image': finalImageUrl,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      // Reset State
      setState(() {
        _selectedImage = null;
        _previewUrl = null;
        _urlController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Banner saved successfully"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Banner upload failed: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    if (mounted) setState(() => _isUploading = false);
  }

  // 🗑 Delete Banner
  Future<void> _deleteBanner(String docId) async {
    await FirebaseFirestore.instance.collection('banners').doc(docId).delete();
  }

  // Wrapper to handle the manual upload button click
  Future<void> _handleUrlPreview() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    setState(() => _isUploading = true);
    final uploadedUrl = await _uploadUrlToCloudinary(url);

    if (mounted) {
      setState(() {
        _isUploading = false;
        if (uploadedUrl != null) {
          _previewUrl = uploadedUrl;
          _selectedImage = null;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Invalid Image URL"),
              backgroundColor: Colors.red,
            ),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? previewImage;
    if (_selectedImage != null) {
      previewImage = FileImage(_selectedImage!);
    } else if (_previewUrl != null) {
      previewImage = NetworkImage(_previewUrl!);
    } else if (_urlController.text.isNotEmpty && _previewUrl == null) {
      // Show preview directly from text field if available (before upload)
      // This is optional but helps user see what they pasted
      try {
        previewImage = NetworkImage(_urlController.text.trim());
      } catch (_) {}
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Manage Banners")),
      body: Column(
        children: [
          // 🔼 UPLOAD SECTION
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.grey[100],
            child: Column(
              children: [
                // FIXED: Image Container UI
                Container(
                  height: 180, // Increased height slightly
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  // ClipRRect ensures the image doesn't bleed outside the border radius
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: previewImage != null
                        ? Image(
                            image: previewImage,
                            fit: BoxFit
                                .contain, // FIXED: Shows full image inside box
                            errorBuilder: (context, error, stackTrace) {
                              return const Center(
                                child: Text("Invalid Image Data"),
                              );
                            },
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.image, size: 40, color: Colors.grey),
                              Text("No Image Selected"),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 15),

                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.photo_library),
                      label: const Text("Gallery"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _urlController,
                        decoration: InputDecoration(
                          hintText: "Paste image URL",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(
                              Icons.cloud_upload,
                              color: Colors.green,
                            ),
                            onPressed: _handleUrlPreview,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                SizedBox(
                  width: double.infinity,
                  height: 45,
                  child: ElevatedButton(
                    onPressed: _isUploading ? null : _saveBanner,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                    ),
                    child: _isUploading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text("Save Banner"),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // 🔽 EXISTING BANNERS LIST (Kept mostly same, adjusted fit)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('banners')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final banners = snapshot.data!.docs;

                if (banners.isEmpty) {
                  return const Center(child: Text("No banners found"));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: banners.length,
                  itemBuilder: (context, index) {
                    final data = banners[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 140,
                              width: double.infinity,
                              color: Colors
                                  .grey[200], // Background for transparent PNGs
                              child: Image.network(
                                data['image'],
                                fit: BoxFit
                                    .cover, // Keep cover for the list view, or change to contain if preferred
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.broken_image),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 8,
                            top: 8,
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.red.withOpacity(0.8),
                              child: IconButton(
                                iconSize: 18,
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.white,
                                ),
                                onPressed: () => _deleteBanner(data.id),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
