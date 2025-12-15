import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GPS Detector',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const PermissionScreen(),
    );
  }
}

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _isLoading = true;
  String _message = 'Checking permissions...';

  @override
  void initState() {
    super.initState();
    _checkInitialPermission();
  }

  Future<void> _checkInitialPermission() async {
    // Check if services are enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _isLoading = false;
        _message = 'Location services are disabled. Please enable them.';
      });
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {
      _navigateToDetector();
    } else {
      setState(() {
        _isLoading = false;
        _message = 'Location permission is required to detect GPS status.';
      });
    }
  }

  Future<void> _requestPermission() async {
    setState(() {
      _isLoading = true;
    });

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Try to request service enablement (platform specific, but we'll ask user to do it)
      await Geolocator.openLocationSettings();
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _isLoading = false;
          _message = 'Location services are still disabled.';
        });
        return;
      }
    }

    LocationPermission permission = await Geolocator.requestPermission();

    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {
      _navigateToDetector();
    } else if (permission == LocationPermission.denied) {
      setState(() {
        _isLoading = false;
        _message = 'Permission denied. Please grant permission.';
      });
    } else if (permission == LocationPermission.deniedForever) {
      setState(() {
        _isLoading = false;
        _message =
            'Permission is permanently denied. Please enable it in App Settings.';
      });
    }
  }

  void _navigateToDetector() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const LocationDetectorScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Welcome')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _isLoading
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 80, color: Colors.blue),
                    const SizedBox(height: 24),
                    Text(
                      _message,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _requestPermission,
                      child: const Text('Grant Permission'),
                    ),
                    if (_message.contains('permanently denied'))
                      TextButton(
                        onPressed: () => Geolocator.openAppSettings(),
                        child: const Text('Open App Settings'),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class LocationDetectorScreen extends StatefulWidget {
  const LocationDetectorScreen({super.key});

  @override
  State<LocationDetectorScreen> createState() => _LocationDetectorScreenState();
}

class _LocationDetectorScreenState extends State<LocationDetectorScreen> {
  String _statusMessage = 'Checking...';
  bool _isMockLocation = false;
  bool _isLoading = true;
  Color _statusColor = Colors.grey;

  @override
  void initState() {
    super.initState();
    _checkLocationStatus();
  }

  Future<void> _checkLocationStatus() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Checking...';
    });

    try {
      // We assume permissions are granted since we came from PermissionScreen,
      // but double check is safe or just get position.
      Position position = await Geolocator.getCurrentPosition();

      setState(() {
        _isMockLocation = position.isMocked;
        if (_isMockLocation) {
          _statusMessage = 'FAKE LOCATION DETECTED';
          _statusColor = Colors.red;
        } else {
          _statusMessage = 'REAL LOCATION';
          _statusColor = Colors.green;
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: $e';
        _statusColor = Colors.red;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GPS Detector'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (_isLoading)
                const CircularProgressIndicator()
              else ...[
                Icon(
                  _isMockLocation
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline,
                  color: _statusColor,
                  size: 100,
                ),
                const SizedBox(height: 20),
                Text(
                  _statusMessage,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: _statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: _checkLocationStatus,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Status'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
