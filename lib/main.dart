import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' as html;
import 'package:camera/camera.dart';

List<CameraDescription> cameras = [];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cameras = await availableCameras();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: CameraScreen(),
    );
  }
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? controller;
  bool _isCameraInitialized = false;

  int selectedCameraIndex = 0;
  int selectedFilter = 0;

  final List<String> filterNames = [
    "Normal",
    "Sepia",
    "B&W",
    "Cool",
  ];

  @override
  void initState() {
    super.initState();
    if (cameras.isNotEmpty) {
      onNewCameraSelected(cameras[0]);
    }
  }

  // ================= CAMERA =================

  void onNewCameraSelected(CameraDescription desc) async {
    await controller?.dispose();

    controller = CameraController(
      desc,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await controller!.initialize();

    if (!mounted) return;
    setState(() => _isCameraInitialized = true);
  }

  void switchCamera() {
    if (cameras.length < 2) return;

    selectedCameraIndex =
        (selectedCameraIndex + 1) % cameras.length;

    onNewCameraSelected(cameras[selectedCameraIndex]);
  }

  // ================= FILTER PREVIEW (Overlay) =================

  Color getOverlayColor() {
    switch (selectedFilter) {
      case 1:
        return Colors.brown.withOpacity(0.25);
      case 2:
        return Colors.grey.withOpacity(0.5);
      case 3:
        return Colors.blue.withOpacity(0.25);
      default:
        return Colors.transparent;
    }
  }

  void changeFilter() {
    setState(() {
      selectedFilter =
          (selectedFilter + 1) % filterNames.length;
    });
  }

  // ================= TAKE PICTURE WITH FILTER =================

  Future<void> takePicture() async {
    if (controller == null || !controller!.value.isInitialized) return;

    final picture = await controller!.takePicture();
    final bytes = await picture.readAsBytes();

    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);

    final img = html.ImageElement(src: url);
    await img.onLoad.first;

    final canvas = html.CanvasElement(
      width: img.width,
      height: img.height,
    );

    final ctx = canvas.context2D;

    // 🎨 ใส่ฟิลเตอร์จริงลงรูป
    switch (selectedFilter) {
      case 1:
        ctx.filter = "sepia(100%)";
        break;
      case 2:
        ctx.filter = "grayscale(100%)";
        break;
      case 3:
        ctx.filter = "brightness(1.3) saturate(1.1)";
        break;
      default:
        ctx.filter = "none";
    }

    ctx.drawImage(img, 0, 0);

    final dataUrl = canvas.toDataUrl("image/png");

    html.AnchorElement(href: dataUrl)
      ..setAttribute(
          "download",
          "filtered_${DateTime.now().millisecondsSinceEpoch}.png")
      ..click();

    html.Url.revokeObjectUrl(url);
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Camera Web App")),

      body: Column(
        children: [
          Expanded(
            child: _isCameraInitialized
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(controller!),

                      // Overlay preview filter
                      Container(
                        color: getOverlayColor(),
                      ),
                    ],
                  )
                : const Center(
                    child: CircularProgressIndicator(),
                  ),
          ),

          const SizedBox(height: 10),

          Text(
            "Filter: ${filterNames[selectedFilter]}",
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: const Icon(Icons.filter, size: 40),
                onPressed: changeFilter,
              ),
              IconButton(
                icon: const Icon(Icons.camera, size: 40),
                onPressed: takePicture,
              ),
              IconButton(
                icon: const Icon(Icons.cameraswitch, size: 40),
                onPressed: switchCamera,
              ),
            ],
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
