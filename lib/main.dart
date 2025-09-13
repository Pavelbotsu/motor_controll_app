import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ESP32 Motor Control',
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blue,
        scaffoldBackgroundColor: Colors.black,
      ),
      home: ConnectionScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class ConnectionScreen extends StatefulWidget {
  @override
  _ConnectionScreenState createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final TextEditingController _ipController = TextEditingController();
  bool isConnecting = false;
  List<String> recentIPs = [];

  @override
  void initState() {
    super.initState();
    // Default ESP32 IP (you can change this)
    _ipController.text = "192.168.1.100";
    // Load recent IPs
    recentIPs = [
      "192.168.1.100",
      "192.168.1.101", 
      "192.168.1.102",
      "192.168.4.1", // ESP32 AP mode default
    ];
  }

  Future<void> _testConnection(String ip) async {
    setState(() {
      isConnecting = true;
    });

    try {
      final response = await http.get(
        Uri.parse('http://$ip/status'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 5));

      if (response.statusCode == 200) {
        // Connection successful
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MotorControlScreen(espIP: ip),
          ),
        );
      } else {
        _showError('ESP32 not responding correctly');
      }
    } catch (e) {
      _showError('Cannot connect to ESP32: $e');
    } finally {
      setState(() {
        isConnecting = false;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }

  Widget _buildIPCard(String ip) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 20),
      child: ElevatedButton(
        onPressed: isConnecting ? null : () => _testConnection(ip),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          minimumSize: Size(double.infinity, 60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 5,
        ),
        child: Row(
          children: [
            Icon(Icons.wifi, size: 24),
            SizedBox(width: 15),
            Expanded(
              child: Text(
                ip,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Connect to ESP32',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(height: 30),
            Icon(
              Icons.wifi,
              size: 80,
              color: Colors.blue,
            ),
            SizedBox(height: 20),
            Text(
              'Setup Instructions',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'WiFi HTTP Motor Control',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
            SizedBox(height: 40),

            // IP Input
            Container(
              margin: EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _ipController,
                style: TextStyle(color: Colors.white, fontSize: 18),
                decoration: InputDecoration(
                  labelText: 'ESP32 IP Address',
                  labelStyle: TextStyle(color: Colors.blue),
                  hintText: 'e.g., 192.168.1.100',
                  hintStyle: TextStyle(color: Colors.grey),
                  prefixIcon: Icon(Icons.language, color: Colors.blue),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.blue),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.blue, width: 2),
                  ),
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
              ),
            ),

            SizedBox(height: 20),

            // Connect Button
            Container(
              margin: EdgeInsets.symmetric(horizontal: 20),
              child: ElevatedButton(
                onPressed: isConnecting ? null : () => _testConnection(_ipController.text.trim()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  minimumSize: Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: isConnecting 
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 15),
                          Text('Connecting...', style: TextStyle(fontSize: 18)),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.link),
                          SizedBox(width: 10),
                          Text('Connect', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
              ),
            ),

            SizedBox(height: 15),

            // Auto-Scan Button
            Container(
              margin: EdgeInsets.symmetric(horizontal: 20),
              child: ElevatedButton(
                onPressed: (isScanning || isConnecting) ? null : _scanNetwork,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  minimumSize: Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isScanning
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 15),
                          Text('Scanning Network...'),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search),
                          SizedBox(width: 10),
                          Text('Auto-Find ESP32'),
                        ],
                      ),
              ),
            ),

            SizedBox(height: 40),

            // Recent/Suggested IPs
            Container(
              alignment: Alignment.centerLeft,
              margin: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Quick Connect',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(height: 15),

            ...recentIPs.map((ip) => _buildIPCard(ip)).toList(),

            SizedBox(height: 40),

            // Instructions
            Container(
              margin: EdgeInsets.all(20),
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue),
                      SizedBox(width: 10),
                      Text(
                        'Setup Instructions',
                        style: TextStyle(
                          color: Colors.blue,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 15),
                  Text(
                    '1. Upload the ESP32 code to your device\n'
                    '2. Connect ESP32 to your WiFi network\n'
                    '3. Find the ESP32 IP address from Serial Monitor\n'
                    '4. Enter the IP address above and connect',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),

            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

class MotorControlScreen extends StatefulWidget {
  final String espIP;

  MotorControlScreen({required this.espIP});

  @override
  _MotorControlScreenState createState() => _MotorControlScreenState();
}

class _MotorControlScreenState extends State<MotorControlScreen> {
  bool isConnected = true;
  bool isMotorOn = false;
  double motorSpeed = 100.0;
  Timer? _statusTimer;
  String connectionStatus = "Connected";

  @override
  void initState() {
    super.initState();
    _startStatusCheck();
  }

  void _startStatusCheck() {
    _statusTimer = Timer.periodic(Duration(seconds: 5), (timer) {
      _checkStatus();
    });
  }

  Future<void> _checkStatus() async {
    try {
      final response = await http.get(
        Uri.parse('http://${widget.espIP}/status'),
      ).timeout(Duration(seconds: 3));

      if (response.statusCode == 200) {
        setState(() {
          isConnected = true;
          connectionStatus = "Connected";
        });
      } else {
        setState(() {
          isConnected = false;
          connectionStatus = "Connection Error";
        });
      }
    } catch (e) {
      setState(() {
        isConnected = false;
        connectionStatus = "Offline";
      });
    }
  }

  Future<void> _sendCommand(String command, int value) async {
    try {
      final response = await http.post(
        Uri.parse('http://${widget.espIP}/motor'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'command': command,
          'value': value,
        }),
      ).timeout(Duration(seconds: 5));

      if (response.statusCode == 200) {
        print('Command sent successfully: $command:$value');
        setState(() {
          isConnected = true;
          connectionStatus = "Connected";
        });
      } else {
        _showError('Command failed');
      }
    } catch (e) {
      _showError('Cannot send command: $e');
      setState(() {
        isConnected = false;
        connectionStatus = "Offline";
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _turnMotorOn() {
    setState(() {
      isMotorOn = true;
    });
    _sendCommand('ON', motorSpeed.toInt());
  }

  void _turnMotorOff() {
    setState(() {
      isMotorOn = false;
      motorSpeed = 100.0;
    });
    _sendCommand('OFF', 0);
  }

  void _updateMotorSpeed(double value) {
    if (isMotorOn) {
      setState(() {
        motorSpeed = value;
      });
      _sendCommand('SPEED', value.toInt());
    }
  }

  void _disconnect() {
    _statusTimer?.cancel();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Motor Control',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: _disconnect,
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Connection status
            Container(
              padding: EdgeInsets.all(16),
              margin: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isConnected ? Colors.green : Colors.red, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        isConnected ? Icons.wifi : Icons.wifi_off,
                        color: isConnected ? Colors.green : Colors.red,
                      ),
                      SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.espIP,
                            style: TextStyle(
                              color: isConnected ? Colors.green : Colors.red,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            connectionStatus,
                            style: TextStyle(
                              color: isConnected ? Colors.green : Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: _disconnect,
                    icon: Icon(Icons.close, color: Colors.red),
                  ),
                ],
              ),
            ),

            // Current Speed Display
            Container(
              padding: EdgeInsets.all(30),
              margin: EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.blue, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    'Current Speed',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 15),
                  Text(
                    '${isMotorOn ? motorSpeed.toInt() : 0}',
                    style: TextStyle(
                      fontSize: 72,
                      fontWeight: FontWeight.bold,
                      color: isMotorOn ? Colors.green : Colors.red,
                    ),
                  ),
                  Text(
                    'RPM',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 40),

            // Control Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // ON Button
                ElevatedButton(
                  onPressed: isConnected && !isMotorOn ? _turnMotorOn : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isMotorOn ? Colors.green : Colors.green[700],
                    foregroundColor: Colors.white,
                    minimumSize: Size(130, 90),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: isMotorOn ? 12 : 6,
                    shadowColor: Colors.green.withOpacity(0.5),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.power_settings_new, size: 35),
                      SizedBox(height: 8),
                      Text(
                        'ON',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // OFF Button
                ElevatedButton(
                  onPressed: isConnected && isMotorOn ? _turnMotorOff : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: !isMotorOn ? Colors.red : Colors.red[700],
                    foregroundColor: Colors.white,
                    minimumSize: Size(130, 90),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: !isMotorOn ? 12 : 6,
                    shadowColor: Colors.red.withOpacity(0.5),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.power_off, size: 35),
                      SizedBox(height: 8),
                      Text(
                        'OFF',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: 50),

            // Speed Slider
            Container(
              margin: EdgeInsets.symmetric(horizontal: 20),
              padding: EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isMotorOn ? Colors.blue : Colors.grey[600]!,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Speed Control',
                        style: TextStyle(
                          fontSize: 20,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isMotorOn ? Colors.blue : Colors.grey[700],
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Text(
                          '${motorSpeed.toInt()}',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 25),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: isMotorOn ? Colors.blue : Colors.grey[600],
                      inactiveTrackColor: Colors.grey[700],
                      thumbColor: isMotorOn ? Colors.blue : Colors.grey[600],
                      overlayColor: Colors.blue.withAlpha(32),
                      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 18),
                      overlayShape: RoundSliderOverlayShape(overlayRadius: 28),
                      trackHeight: 6,
                    ),
                    child: Slider(
                      value: motorSpeed,
                      min: 100,
                      max: 1200,
                      divisions: 1100,
                      onChanged: isMotorOn ? _updateMotorSpeed : null,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('100', style: TextStyle(color: Colors.white70, fontSize: 16)),
                      Text('1200', style: TextStyle(color: Colors.white70, fontSize: 16)),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: 40),

            // Status indicator
            Container(
              padding: EdgeInsets.symmetric(horizontal: 25, vertical: 15),
              decoration: BoxDecoration(
                color: isMotorOn ? Colors.green[800] : Colors.red[800],
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: (isMotorOn ? Colors.green : Colors.red).withOpacity(0.3),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isMotorOn ? Icons.play_circle_filled : Icons.stop_circle,
                    color: Colors.white,
                    size: 24,
                  ),
                  SizedBox(width: 10),
                  Text(
                    isMotorOn ? 'Motor Running' : 'Motor Stopped',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }
}