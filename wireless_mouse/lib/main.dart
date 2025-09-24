import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/io.dart';

void main() => runApp(MousePadApp());

class MousePadApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Phone MousePad',
      theme: ThemeData.dark(),
      home: MousePadHome(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MousePadHome extends StatefulWidget {
  @override
  _MousePadHomeState createState() => _MousePadHomeState();
}

class _MousePadHomeState extends State<MousePadHome> {
  final TextEditingController _ipController =
      TextEditingController(text: 'ws://10.178.193.237:5000'); // adjust to your hotspot IP
  IOWebSocketChannel? _channel;
  bool _connected = false;

  double _sensitivity = 3.75; // Max DPI (~3000)
  Offset? _lastPos;

  // Batch MOVE deltas
  Offset _moveBuffer = Offset.zero;
  Timer? _sendTimer;

  void _connect() {
    if (_channel != null) _channel!.sink.close();
    try {
      final uri = Uri.parse(_ipController.text.trim());
      _channel = IOWebSocketChannel.connect(uri);
      _channel!.stream.listen((_) {}, onDone: () => setState(() => _connected = false), onError: (_) => setState(() => _connected = false));
      setState(() => _connected = true);

      // Start timer to send batched MOVE every 8ms
      _sendTimer?.cancel();
      _sendTimer = Timer.periodic(Duration(milliseconds: 8), (_) {
        if (_moveBuffer != Offset.zero) {
          _send({'type': 'MOVE', 'dx': _moveBuffer.dx, 'dy': _moveBuffer.dy});
          _moveBuffer = Offset.zero;
        }
      });
    } catch (e) {
      setState(() => _connected = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Connection failed: $e')));
    }
  }

  void _disconnect() {
    _channel?.sink.close();
    _sendTimer?.cancel();
    setState(() => _connected = false);
  }

  void _send(Map data) {
    if (_connected && _channel != null) {
      // Compact JSON string for fast transfer
      _channel!.sink.add(jsonEncode(data));
    }
  }

  void _addMove(double dx, double dy) {
    // Accumulate deltas
    _moveBuffer = Offset(_moveBuffer.dx + dx, _moveBuffer.dy + dy);
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _sendTimer?.cancel();
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connectColor = _connected ? Colors.green : Colors.red;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Phone MousePad'),
        actions: [Padding(padding: const EdgeInsets.symmetric(horizontal: 8.0), child: Icon(Icons.circle, color: connectColor))],
      ),
      body: Column(
        children: [
          // Connection row
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ipController,
                    decoration: InputDecoration(labelText: 'WebSocket server (ws://IP:PORT)', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _connected ? _disconnect : _connect, child: Text(_connected ? 'Disconnect' : 'Connect')),
              ],
            ),
          ),

          // Sensitivity slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              children: [
                const Text('Sensitivity'),
                Expanded(
                  child: Slider(
                    min: 0.5,
                    max: 5.0,
                    divisions: 45,
                    value: _sensitivity,
                    onChanged: (v) => setState(() => _sensitivity = v),
                  ),
                ),
                Text(_sensitivity.toStringAsFixed(2)),
              ],
            ),
          ),

          // Touchpad area
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Card(
                child: Listener(
                  onPointerDown: (ev) => _lastPos = ev.position,
                  onPointerMove: (ev) {
                    if (_lastPos != null) {
                      final dx = (ev.position.dx - _lastPos!.dx) * _sensitivity;
                      final dy = (ev.position.dy - _lastPos!.dy) * _sensitivity;
                      _lastPos = ev.position;
                      _addMove(dx, dy); // batch movement
                    } else {
                      _lastPos = ev.position;
                    }
                  },
                  onPointerUp: (_) => _lastPos = null,
                  child: GestureDetector(
                    onTap: () => _send({'type': 'CLICK'}),
                    onSecondaryTap: () => _send({'type': 'RIGHT_CLICK'}),
                    onDoubleTap: () => _send({'type': 'DOUBLE_CLICK'}),
                    onLongPress: () => _send({'type': 'RIGHT_CLICK'}),
                    onVerticalDragUpdate: (details) => _send({'type': 'SCROLL', 'dy': details.delta.dy * _sensitivity}),
                    child: Container(
                      color: Colors.grey[900],
                      child: Center(
                        child: Text(
                          'Touchpad area\n\n- Tap: Left click\n- Double tap: Double click\n- Long press / Two-finger: Right click\n- Drag: Move cursor\n- Vertical drag: Scroll',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[300]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Buttons
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(child: ElevatedButton.icon(onPressed: () => _send({'type': 'CLICK'}), icon: Icon(Icons.mouse), label: Text('Left Click'))),
                const SizedBox(width: 8),
                Expanded(child: ElevatedButton.icon(onPressed: () => _send({'type': 'RIGHT_CLICK'}), icon: Icon(Icons.mouse_outlined), label: Text('Right Click'))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
