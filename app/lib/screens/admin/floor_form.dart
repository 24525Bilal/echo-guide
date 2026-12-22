import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import '../../services/api_service.dart';

import '../../models/building.dart';

class FloorFormScreen extends StatefulWidget {
  final int buildingId;
  final Floor? floor;

  const FloorFormScreen({super.key, required this.buildingId, this.floor});

  @override
  State<FloorFormScreen> createState() => _FloorFormScreenState();
}

class _FloorFormScreenState extends State<FloorFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _numberController = TextEditingController();
  Uint8List? _imageBytes;
  String? _imageName;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.floor != null) {
      _nameController.text = widget.floor!.floorName;
      _numberController.text = widget.floor!.floorNumber.toString();
      // If we had the image bytes locally we could show them, 
      // but for now we'll just show the name if an image exists on server
      if (widget.floor!.floorPlanUrl != null) {
        _imageName = 'Existing image on server';
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _imageName = pickedFile.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.floor?.floorPlanUrl != null && _imageBytes != null) {
      final replace = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
        title: const Text('Replace floor plan?'),
        content: const Text('This removes the visitor pins and unlists this floor. Review navigation paths before using a different plan.'),
        actions: [
          TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Replace')),
        ],
      ));
      if (!mounted || replace != true) return;
    }

    setState(() => _isLoading = true);
    try {
      final api = ApiService.owner;
      if (widget.floor == null) {
        final floorId = await api.uploadFloorPlanBytes(
          widget.buildingId,
          int.parse(_numberController.text),
          _nameController.text,
          _imageBytes,
          _imageName,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Floor created successfully (ID: $floorId)')),
          );
          Navigator.pop(context, true);
        }
      } else {
        await api.updateFloor(
          widget.buildingId,
          widget.floor!.id,
          int.parse(_numberController.text),
          _nameController.text,
          _imageBytes,
          _imageName,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Floor updated successfully')),
          );
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Upload failed: $e'),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.floor == null ? 'Add Floor' : 'Edit Floor'),
        backgroundColor: const Color(0xfff6f8f7),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _numberController,
                decoration: const InputDecoration(
                  labelText: 'Floor Number (e.g., 0 for G, 1 for 1st)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.layers),
                ),
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? 'Enter floor number' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Floor Name (e.g., Ground Floor)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.label),
                ),
                validator: (v) => v!.isEmpty ? 'Enter floor name' : null,
              ),
              const SizedBox(height: 24),
              const Text('Floor Plan Image (optional)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                  'Upload a floor plan photo to use as background in the map editor.',
                  style: TextStyle(fontSize: 13, color: Color(0xff526966))),
              const SizedBox(height: 8),

              // Image picker area
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: const Color(0xffe5ece9),
                    border: Border.all(color: Color(0xff526966)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _imageBytes == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo,
                                size: 48, color: Color(0xff526966)),
                            SizedBox(height: 8),
                            Text('Tap to select floor plan image',
                                style: TextStyle(
                                    color: Color(0xff526966), fontSize: 16)),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(_imageBytes!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: 200),
                        ),
                ),
              ),

              // Explicit upload button for clarity
              if (_imageBytes == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Choose Image File'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Color(0xff00675d)),
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.green, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _imageName ?? 'Image selected',
                          style: const TextStyle(
                              color: Colors.green, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            setState(() {
                              _imageBytes = null;
                              _imageName = null;
                            }),
                        child: const Text('Remove',
                            style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _save,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save),
                label: Text(_isLoading ? (widget.floor == null ? 'Creating...' : 'Updating...') : (widget.floor == null ? 'Create Floor' : 'Update Floor'),
                    style: const TextStyle(fontSize: 18)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xff00675d),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
