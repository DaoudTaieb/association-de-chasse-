import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../../config/theme.dart';
import '../../models/app_user_model.dart';
import '../../models/chat_model.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final AuthService _authService = AuthService();
  final ChatService _chatService = ChatService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();
  
  bool _isRecording = false;
  String? _audioPath;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  // --- ACTIONS ---

  void _sendTextMessage(AppUser user) async {
    if (_messageController.text.trim().isEmpty) return;
    final text = _messageController.text.trim();
    _messageController.clear();
    
    final message = ChatMessage(
      id: '', senderId: user.uid, senderName: user.fullName,
      senderPhotoUrl: user.profileImageUrl, text: text,
      timestamp: DateTime.now(), type: MessageType.text,
    );
    await _chatService.sendMessage(user.groupId ?? '', message);
  }

  void _sendImageMessage(AppUser user) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (image == null) return;

    // Upload image
    final bytes = await image.readAsBytes();
    final url = await _chatService.uploadMedia(bytes, user.groupId!, 'jpg');
    if (url != null) {
      final message = ChatMessage(
        id: '', senderId: user.uid, senderName: user.fullName,
        senderPhotoUrl: user.profileImageUrl, text: '[Image]',
        mediaUrl: url, type: MessageType.image,
        timestamp: DateTime.now(),
      );
      await _chatService.sendMessage(user.groupId!, message);
    }
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/vocal_${DateTime.now().millisecondsSinceEpoch}.m4a';
        
        const config = RecordConfig();
        await _audioRecorder.start(config, path: path);
        setState(() { _isRecording = true; _audioPath = path; });
      }
    } catch (e) {
      debugPrint('Error starting record: $e');
    }
  }

  Future<void> _stopRecording(AppUser user) async {
    try {
      final path = await _audioRecorder.stop();
      setState(() { _isRecording = false; });
      
      if (path != null) {
        // Lire les bytes (marche sur web et mobile)
        final response = await http.get(Uri.parse(path));
        final bytes = response.bodyBytes;
        
        final url = await _chatService.uploadMedia(bytes, user.groupId!, 'm4a');
        if (url != null) {
          final message = ChatMessage(
            id: '', senderId: user.uid, senderName: user.fullName,
            senderPhotoUrl: user.profileImageUrl, text: '[Vocal]',
            mediaUrl: url, type: MessageType.audio,
            timestamp: DateTime.now(),
          );
          await _chatService.sendMessage(user.groupId!, message);
        }
      }
    } catch (e) {
      debugPrint('Error stopping record: $e');
    }
  }

  // --- UI ---

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _authService.appUserStream(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) return const Center(child: CircularProgressIndicator());

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Discussion de Groupe', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(user.groupName ?? 'Chargement...', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          body: Container(
            decoration: const BoxDecoration(gradient: AppColors.darkGradient),
            child: Column(
              children: [
                Expanded(child: _buildMessageList(user)),
                _buildMessageInput(user),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessageList(AppUser user) {
    return StreamBuilder<List<ChatMessage>>(
      stream: _chatService.getMessages(user.groupId ?? ''),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final messages = snapshot.data!;
        return ListView.builder(
          controller: _scrollController,
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          itemCount: messages.length,
          itemBuilder: (context, index) => _buildMessageRow(messages[index], messages[index].senderId == user.uid),
        );
      },
    );
  }

  Widget _buildMessageRow(ChatMessage message, bool isMe) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) _buildAvatar(message),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, right: 4, bottom: 4),
                  child: Text(isMe ? 'Moi' : message.senderName, style: const TextStyle(color: AppColors.secondary, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                _buildMessageBubble(message, isMe),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isMe) _buildAvatar(message),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _buildAvatar(ChatMessage message) {
    return Container(
      width: 32, height: 32,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3))),
      child: ClipOval(
        child: message.senderPhotoUrl != null
          ? CachedNetworkImage(imageUrl: message.senderPhotoUrl!, fit: BoxFit.cover)
          : Container(color: AppColors.primary.withValues(alpha: 0.1), child: Center(child: Text(message.senderName[0].toUpperCase(), style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold)))),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, bool isMe) {
    return Container(
      padding: message.type == MessageType.image ? EdgeInsets.zero : const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isMe ? AppColors.primary : AppColors.cardDark,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16), topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(isMe ? 16 : 0), bottomRight: Radius.circular(isMe ? 0 : 16),
        ),
        border: isMe ? null : Border.all(color: AppColors.cardDarkElevated),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.type == MessageType.text)
            Text(message.text, style: const TextStyle(color: Colors.white, fontSize: 14)),
          
          if (message.type == MessageType.image)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: CachedNetworkImage(
                imageUrl: message.mediaUrl!,
                placeholder: (context, url) => const SizedBox(width: 200, height: 200, child: Center(child: CircularProgressIndicator())),
                fit: BoxFit.cover,
              ),
            ),

          if (message.type == MessageType.audio)
            AudioPlayerWidget(url: message.mediaUrl!, isMe: isMe),

          const SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: message.type == MessageType.image ? 8 : 0, vertical: message.type == MessageType.image ? 4 : 0),
            child: Text(DateFormat('HH:mm').format(message.timestamp), style: TextStyle(color: isMe ? Colors.white60 : AppColors.textMuted, fontSize: 9)),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput(AppUser user) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      decoration: BoxDecoration(color: AppColors.backgroundDark, border: Border(top: BorderSide(color: AppColors.cardDarkElevated.withValues(alpha: 0.5)))),
      child: Row(
        children: [
          // IMAGE BUTTON
          IconButton(icon: const Icon(BoxIcons.bx_image_add, color: AppColors.secondary), onPressed: () => _sendImageMessage(user)),
          
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.cardDarkElevated)),
              child: _isRecording 
                ? const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('Enregistrement en cours...', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold)))
                : TextField(controller: _messageController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Message...', border: InputBorder.none), onSubmitted: (_) => _sendTextMessage(user)),
            ),
          ),
          
          const SizedBox(width: 8),

          // VOCAL OR SEND BUTTON
          GestureDetector(
            onLongPress: _startRecording,
            onLongPressUp: () => _stopRecording(user),
            child: CircleAvatar(
              backgroundColor: _isRecording ? AppColors.danger : AppColors.primary,
              child: _messageController.text.isNotEmpty && !_isRecording
                ? IconButton(icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20), onPressed: () => _sendTextMessage(user))
                : Icon(_isRecording ? Icons.mic_rounded : Icons.mic_none_rounded, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

// --- WIDGET LECTEUR AUDIO ---

class AudioPlayerWidget extends StatefulWidget {
  final String url;
  final bool isMe;
  const AudioPlayerWidget({super.key, required this.url, required this.isMe});

  @override
  State<AudioPlayerWidget> createState() => _AudioPlayerWidgetState();
}

class _AudioPlayerWidgetState extends State<AudioPlayerWidget> {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.onDurationChanged.listen((d) => setState(() => _duration = d));
    _player.onPositionChanged.listen((p) => setState(() => _position = p));
    _player.onPlayerComplete.listen((_) => setState(() => _isPlaying = false));
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _togglePlay() async {
    if (_isPlaying) {
      await _player.pause();
    } else {
      await _player.play(UrlSource(widget.url));
    }
    setState(() => _isPlaying = !_isPlaying);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill, color: widget.isMe ? Colors.white : AppColors.secondary, size: 32),
          onPressed: _togglePlay,
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(width: 100, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)), child: Align(alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: _duration.inMilliseconds > 0 ? _position.inMilliseconds / _duration.inMilliseconds : 0, child: Container(decoration: BoxDecoration(color: widget.isMe ? Colors.white : AppColors.secondary, borderRadius: BorderRadius.circular(2)))))),
            const SizedBox(height: 4),
            Text('${_position.inMinutes}:${(_position.inSeconds % 60).toString().padLeft(2, '0')}', style: TextStyle(color: widget.isMe ? Colors.white70 : AppColors.textMuted, fontSize: 10)),
          ],
        ),
      ],
    );
  }
}
