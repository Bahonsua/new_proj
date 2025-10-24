import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Roboflow Object Detector',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const ObjectDetectionScreen(),
    );
  }
}

class RoboflowDetector {
  static const String _apiKey = 'srrdEa8mmLvUArnonLIu';
  static const String _modelId = 'my-first-project-7s7y1';
  static const String _version = '6';
  static const String _baseUrl = 'https://detect.roboflow.com';

  static Future<Map<String, dynamic>> detectObjects(File imageFile) async {
    try {
      print('=== FIXED COMPRESSION APPROACH ===');

      // Read and properly compress the image
      Uint8List compressedBytes = await _properCompressImage(imageFile);
      print('📊 Final compressed size: ${compressedBytes.length} bytes');

      // Encode as base64
      String base64Image = base64Encode(compressedBytes);
      print('📊 Base64 length: ${base64Image.length} characters');

      String url = '$_baseUrl/$_modelId/$_version?api_key=$_apiKey';
      print('🌐 Calling: $url');

      var request = http.MultipartRequest('POST', Uri.parse(url));
      request.fields['api_key'] = _apiKey;
      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

      var streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('📥 Response status: ${response.statusCode}');
      print('📥 Response body: ${response.body}');

      print('📥 Response status: ${response.statusCode}');
      print('📥 Response body: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ SUCCESS!');
        return json.decode(response.body);
      } else {
        throw Exception('API Error ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Detection failed: $e');
    }
  }

  static Future<Uint8List> _properCompressImage(File imageFile) async {
    try {
      // Read the original file
      Uint8List originalBytes = await imageFile.readAsBytes();
      print('📊 Original size: ${originalBytes.length} bytes');

      // Decode the image
      img.Image? originalImage = img.decodeImage(originalBytes);
      if (originalImage == null) {
        throw Exception('Could not decode image');
      }

      print(
        '🖼️ Original dimensions: ${originalImage.width}x${originalImage.height}',
      );

      // Resize to a reasonable size (max 1024px on the longest side)
      int maxDimension = 1024;
      img.Image resizedImage;

      if (originalImage.width > originalImage.height) {
        resizedImage = img.copyResize(originalImage, width: maxDimension);
      } else {
        resizedImage = img.copyResize(originalImage, height: maxDimension);
      }

      print('🖼️ Resized to: ${resizedImage.width}x${resizedImage.height}');

      // Convert to JPEG with proper encoding
      Uint8List jpegBytes = Uint8List.fromList(
        img.encodeJpg(resizedImage, quality: 85),
      );

      // Verify the JPEG is valid by trying to decode it
      try {
        img.decodeImage(jpegBytes);
        print('✅ JPEG compression successful and valid');
      } catch (e) {
        print('❌ Compressed JPEG is invalid, using original');
        return originalBytes;
      }

      return jpegBytes;
    } catch (e) {
      print('❌ Compression failed: $e');
      // Fallback: return original image bytes
      return await imageFile.readAsBytes();
    }
  }

  static void printEvaluationMetrics() {
    print("📊 === MODEL EVALUATION SUMMARY ===");
    print("mAP@50: 78.08%");
    print("Accuracy: 80%");
    print("Precision: 80%");
    print("Recall: 73%");
    print("F1-Score: 76%");
    print("=================================");
  }
}

// ✅ KEEP THE REST OF YOUR FLUTTER CODE EXACTLY AS BEFORE
// (The ObjectDetectionScreen class with all the UI components)
class ObjectDetectionScreen extends StatefulWidget {
  const ObjectDetectionScreen({super.key});

  @override
  State<ObjectDetectionScreen> createState() => _ObjectDetectionScreenState();
}

class _ObjectDetectionScreenState extends State<ObjectDetectionScreen> {
  File? _selectedImage;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _detectionResults;
  String _errorMessage = '';

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _detectionResults = null;
          _errorMessage = '';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to pick image: $e';
      });
    }
  }

  Future<void> _captureImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.camera);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _detectionResults = null;
          _errorMessage = '';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to capture image: $e';
      });
    }
  }

  Future<void> _analyzeImage() async {
    if (_selectedImage == null) {
      print('❌ No image selected!');
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = '';
      _detectionResults = null;
    });

    try {
      print('🎬 === STARTING ANALYSIS ===');
      print('📷 Selected image: ${_selectedImage!.path}');

      // Run the Roboflow detection
      final results = await RoboflowDetector.detectObjects(_selectedImage!);

      print('🎉 === ANALYSIS COMPLETED SUCCESSFULLY ===');
      print('📊 Results: $results');

      // ✅ Print model evaluation summary after success
      RoboflowDetector.printEvaluationMetrics();

      setState(() {
        _detectionResults = results;
      });
    } catch (e) {
      print('💥 === ANALYSIS FAILED ===');

      // Create user-friendly error message
      String errorMsg = e.toString();
      if (errorMsg.contains('SocketException') ||
          errorMsg.contains('Connection')) {
        errorMsg =
            'Network error. Please check your internet connection and try again.';
      } else if (errorMsg.contains('404')) {
        errorMsg = 'API endpoint not found. Check your model credentials.';
      } else if (errorMsg.contains('401')) {
        errorMsg = 'Invalid API key. Check your Roboflow credentials.';
      } else if (errorMsg.contains('413') || errorMsg.contains('too large')) {
        errorMsg = 'Image too large. Please try with a smaller image.';
      }

      setState(() {
        _errorMessage = errorMsg;
      });
    } finally {
      setState(() {
        _isAnalyzing = false;
      });
      print('🏁 === ANALYSIS PROCESS FINISHED ===');
    }
  }

  Future<void> _testInternetConnection() async {
    try {
      print('🔌 Testing internet connection...');
      final response = await http
          .get(Uri.parse('https://www.google.com'))
          .timeout(Duration(seconds: 10));
      print('✅ Internet connection: OK (${response.statusCode})');
    } catch (e) {
      print('❌ No internet connection: $e');
      setState(() {
        _errorMessage =
            'No internet connection. Please check your WiFi or mobile data.';
      });
    }
  }

  // Call this in initState
  @override
  void initState() {
    super.initState();
    _testInternetConnection();
  }

  Widget _buildResults() {
    if (_detectionResults == null) return Container();

    final predictions = _detectionResults!['predictions'] as List?;

    if (predictions == null || predictions.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(Icons.info, color: Colors.blue[400]),
              SizedBox(width: 10),
              Text('No objects detected'),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📊 Detection Results:',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple[800],
              ),
            ),
            SizedBox(height: 15),
            ...predictions.map((prediction) {
              double confidence =
                  (prediction['confidence'] as double? ?? 0) * 100;
              String className = prediction['class']?.toString() ?? 'Unknown';

              return Container(
                margin: EdgeInsets.only(bottom: 10),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: _getConfidenceColor(confidence),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${confidence.toStringAsFixed(0)}%',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            className,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Confidence: ${confidence.toStringAsFixed(1)}%',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 80) return Colors.green;
    if (confidence >= 60) return Colors.orange;
    return Colors.red;
  }

  void _clearImage() {
    setState(() {
      _selectedImage = null;
      _detectionResults = null;
      _errorMessage = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '🔍 DIP_Proj Object Detector',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.deepPurple,
        elevation: 10,
        actions: [
          if (_selectedImage != null)
            IconButton(
              icon: Icon(Icons.clear),
              onPressed: _clearImage,
              tooltip: 'Clear Image',
            ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Expanded(
                flex: 3,
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.file(
                            _selectedImage!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
                        )
                      : Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.photo_camera,
                                size: 80,
                                color: Colors.grey[400],
                              ),
                              SizedBox(height: 16),
                              Text(
                                'No image selected',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Capture or select an image to analyze',
                                style: TextStyle(color: Colors.grey[500]),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _captureImageFromCamera,
                      icon: Icon(Icons.camera_alt),
                      label: Text('Camera'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _pickImageFromGallery,
                      icon: Icon(Icons.photo_library),
                      label: Text('Gallery'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _selectedImage != null && !_isAnalyzing
                      ? _analyzeImage
                      : null,
                  icon: _isAnalyzing
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Icon(Icons.analytics),
                  label: Text(
                    _isAnalyzing ? 'Analyzing...' : 'Analyze Image',
                    style: TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    disabledBackgroundColor: Colors.grey[400],
                  ),
                ),
              ),
              SizedBox(height: 16),
              if (_errorMessage.isNotEmpty)
                Card(
                  color: Colors.red[50],
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _errorMessage,
                            style: TextStyle(color: Colors.red[800]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_detectionResults != null)
                Expanded(flex: 2, child: _buildResults()),
            ],
          ),
        ),
      ),
    );
  }
}
