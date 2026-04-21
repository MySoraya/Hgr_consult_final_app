import 'package:flutter_webrtc/flutter_webrtc.dart';

class VideoCallService {
  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  RTCVideoRenderer? _localRenderer;
  RTCVideoRenderer? _remoteRenderer;
  String? _currentCallId;
  final Map<String, RTCPeerConnection> _peerConnections = {};

  Future<void> initialize() async {
    final Map<String, dynamic> configuration = {
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
      ]
    };

    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': {'facingMode': 'user'},
    });
  }

  Future<String> createCall(String consultationId) async {
    final callId = 'call_$consultationId';
    _currentCallId = callId;
    return callId;
  }

  Future<void> joinCall(String callId) async {
    _currentCallId = callId;
  }

  Future<void> leaveCall() async {
    await _localStream?.dispose();
    _localStream = null;
    _currentCallId = null;
  }

  Future<void> muteMicrophone(bool mute) async {
    _localStream?.getAudioTracks().forEach((track) {
      track.enabled = !mute;
    });
  }

  Future<void> muteCamera(bool mute) async {
    _localStream?.getVideoTracks().forEach((track) {
      track.enabled = !mute;
    });
  }

  Future<void> switchCamera() async {
    if (_localStream == null) return;
    final videoTrack = _localStream!.getVideoTracks().first;
    await Helper.switchCamera(videoTrack);
  }

  MediaStream? get localStream => _localStream;

  Future<void> dispose() async {
    await _localStream?.dispose();
    _localStream = null;
    _currentCallId = null;
  }
}
