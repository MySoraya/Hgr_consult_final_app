import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hgr_consult/teleconsultation/end_consultation_page.dart';
import 'package:hgr_consult/teleconsultation_service.dart';
import 'package:permission_handler/permission_handler.dart';

class TeleconsultationCallPage extends StatefulWidget {
  final String teleconsultationId;
  final String channelName;
  final String currentUserId;
  final bool isDoctor;
  final String patientName;
  final String doctorName;

  const TeleconsultationCallPage({
    super.key,
    required this.teleconsultationId,
    required this.channelName,
    required this.currentUserId,
    required this.isDoctor,
    required this.patientName,
    required this.doctorName,
  });

  @override
  State<TeleconsultationCallPage> createState() =>
      _TeleconsultationCallPageState();
}

class _TeleconsultationCallPageState extends State<TeleconsultationCallPage> {
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  MediaStream? _localStream;
  bool _localUserJoined = false;
  bool _micOn = true;
  bool _cameraOn = true;
  bool _showChat = false;
  bool _videoFailed = false;
  bool _isInitializing = true;
  final TextEditingController _chatController = TextEditingController();
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _statusSub;

  @override
  void initState() {
    super.initState();
    _statusSub =
        TeleconsultationService.watchTeleconsultation(widget.teleconsultationId)
            .listen(_onTeleUpdate);
    _initWebRTC();
  }

  void _onTeleUpdate(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    if (!snapshot.exists || !mounted) return;
    final status = snapshot.data()?['status'] as String? ?? '';
    if (status == TeleconsultationStatus.cancelled) {
      _showError('Consultation annulée');
      Navigator.of(context).pop();
    }
  }

  Future<void> _initWebRTC() async {
    try {
      final statuses =
          await [Permission.camera, Permission.microphone].request();
      final cameraGranted = statuses[Permission.camera]?.isGranted ?? false;
      final micGranted = statuses[Permission.microphone]?.isGranted ?? false;
      if (!cameraGranted || !micGranted) {
        if (mounted) {
          setState(() {
            _videoFailed = true;
            _isInitializing = false;
          });
        }
        _showError('Permissions caméra/micro refusées');
        return;
      }

      await _localRenderer.initialize();
      await _remoteRenderer.initialize();

      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {'facingMode': 'user'},
      });

      _localRenderer.srcObject = _localStream;

      if (mounted) {
        setState(() {
          _localUserJoined = true;
          _isInitializing = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _videoFailed = true;
        _isInitializing = false;
      });
      _showError('Impossible de démarrer la vidéo');
    }
  }

  Future<void> _endCall() async {
    await _disposeWebRTC();
    if (!mounted) return;
    if (widget.isDoctor) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => EndConsultationPage(
            teleconsultationId: widget.teleconsultationId,
            patientName: widget.patientName,
          ),
        ),
      );
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _disposeWebRTC() async {
    await _localStream?.dispose();
    await _localRenderer.dispose();
    await _remoteRenderer.dispose();
    _localStream = null;
  }

  Future<void> _toggleMic() async {
    if (_localStream == null) return;
    _localStream!.getAudioTracks().forEach((track) {
      track.enabled = !_micOn;
    });
    if (!mounted) return;
    setState(() => _micOn = !_micOn);
  }

  Future<void> _toggleCamera() async {
    if (_localStream == null) return;
    _localStream!.getVideoTracks().forEach((track) {
      track.enabled = !_cameraOn;
    });
    if (!mounted) return;
    setState(() => _cameraOn = !_cameraOn);
  }

  Future<void> _switchCamera() async {
    if (_localStream == null) return;
    final videoTrack = _localStream!.getVideoTracks().first;
    await Helper.switchCamera(videoTrack);
  }

  Future<void> _sendMessage() async {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    _chatController.clear();
    await TeleconsultationService.sendFallbackMessage(
      teleId: widget.teleconsultationId,
      senderId: widget.currentUserId,
      text: text,
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: Colors.red, content: Text(msg)),
    );
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _chatController.dispose();
    _disposeWebRTC();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: _buildVideoBody()),
            if (_videoFailed) _buildFailedBanner(),
            Align(alignment: Alignment.bottomCenter, child: _buildControls()),
            if (_showChat)
              Align(
                  alignment: Alignment.bottomCenter, child: _buildChatPanel()),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoBody() {
    if (_isInitializing && !_videoFailed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Colors.white),
            const SizedBox(height: 12),
            Text(
              'Initialisation vidéo...',
              style: GoogleFonts.poppins(color: Colors.white70),
            ),
          ],
        ),
      );
    }
    if (_videoFailed) {
      return Center(
        child: Text('Mode chat actif',
            style: GoogleFonts.poppins(color: Colors.white70)),
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          child: _remoteRenderer.textureId != null
              ? ClipRect(
                  child: RTCVideoView(_remoteRenderer),
                )
              : Container(
                  color: const Color(0xFF1A2744),
                  child: Center(
                    child: Text(
                      'En attente de connexion...',
                      style: GoogleFonts.poppins(color: Colors.white70),
                    ),
                  ),
                ),
        ),
        if (_localUserJoined)
          Positioned(
            right: 12,
            bottom: 110,
            child: GestureDetector(
              onTap: _switchCamera,
              child: SizedBox(
                width: 110,
                height: 150,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: RTCVideoView(_localRenderer, mirror: true),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFailedBanner() {
    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: Colors.orange, borderRadius: BorderRadius.circular(12)),
        child: Text(
          'Vidéo indisponible',
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      color: const Color(0xFF0A1628),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            onPressed: _toggleMic,
            icon: Icon(_micOn ? Icons.mic : Icons.mic_off,
                color: _micOn ? Colors.white : Colors.red),
          ),
          IconButton(
            onPressed: _toggleCamera,
            icon: Icon(_cameraOn ? Icons.videocam : Icons.videocam_off,
                color: _cameraOn ? Colors.white : Colors.red),
          ),
          InkWell(
            onTap: _endCall,
            child: const CircleAvatar(
              radius: 24,
              backgroundColor: Colors.red,
              child: Icon(Icons.call_end, color: Colors.white),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _showChat = !_showChat),
            icon: Icon(_showChat ? Icons.chat : Icons.chat_outlined,
                color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildChatPanel() {
    return Container(
      height: 250,
      margin: const EdgeInsets.only(bottom: 70),
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: Color(0xFF13213A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: TeleconsultationService.watchFallbackMessages(
                  widget.teleconsultationId),
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? [];
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (_, index) {
                    final data = docs[index].data();
                    final mine = data['senderId'] == widget.currentUserId;
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color:
                              mine ? const Color(0xFF0066CC) : Colors.white24,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(data['text']?.toString() ?? '',
                            style: GoogleFonts.poppins(color: Colors.white)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatController,
                  style: GoogleFonts.poppins(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Message...',
                    hintStyle: TextStyle(color: Colors.white54),
                    border: InputBorder.none,
                  ),
                ),
              ),
              IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send, color: Colors.white)),
            ],
          ),
        ],
      ),
    );
  }
}
